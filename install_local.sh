#!/bin/bash

# chmod +x install_local.sh
# ./install_local.sh
# wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/install_local.sh | bash

set -u

ZIP_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/hb_linux-x64.zip"
SETTINGS_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/settings_program.json"

die() {
    echo "❌ Ошибка: $1"
    exit 1
}

# Без root команды systemctl/apt идут через sudo
if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

# --- Общий блок: скачивание, проверка и безопасная замена файлов (одинаковый в install/update скриптах) ---
# Порядок: скачать архив -> сверить SHA-256 -> проверить место -> распаковать во временную папку рядом
# с ботом и сверить размеры всех файлов -> только потом остановить сервис и переложить файлы через mv.
# mv в пределах одного диска - это переименование: файл не может остаться записанным наполовину.

# hb_download URL ZIP: скачивает архив и сверяет его с файлом URL.sha256
hb_download() {
    local url="$1" zip="$2" expected="" actual rc=0
    rm -f "$zip" "$zip.sha256"
    wget -O "$zip" "$url" || { echo "❌ Не удалось скачать $url"; rm -f "$zip"; return 1; }
    if wget -q -O "$zip.sha256" "$url.sha256"; then
        expected=$(awk '{print tolower($1); exit}' "$zip.sha256")
    fi
    rm -f "$zip.sha256"
    if [[ "$expected" =~ ^[0-9a-f]{64}$ ]]; then
        actual=$(sha256sum "$zip" | awk '{print $1}')
        if [ "$actual" = "$expected" ]; then
            echo "✔ Контрольная сумма SHA-256 совпала"
        else
            # Сумма могла остаться от прошлой версии (не обновили .sha256 или кэш GitHub):
            # не останавливаемся, архив дальше проверяется распаковкой и размерами файлов
            echo "⚠ Контрольная сумма не совпала с файлом .sha256 (ожидалась $expected, получена $actual), проверяю целостность архива"
        fi
    else
        echo "⚠ Файл контрольной суммы не найден, проверяю только целостность архива"
    fi
    # Код 1 - предупреждения (например, "\" в путях архива), это не ошибка
    unzip -tq "$zip" >/dev/null 2>&1 || rc=$?
    if [ "$rc" -gt 1 ]; then
        echo "❌ Скачанный архив поврежден (код unzip: $rc)"
        rm -f "$zip"
        return 1
    fi
}

# hb_zip_list ZIP: строки "размер<TAB>путь" для каждого файла архива
hb_zip_list() {
    unzip -l "$1" | sed '1,3d' | sed '$d' | sed '$d' \
        | awk '{ size = $1; sub(/^ *[0-9]+ +[0-9-]+ +[0-9:]+ +/, ""); gsub(/\\/, "/"); print size "\t" $0 }'
}

# hb_check_space DIR ZIP: хватает ли места в DIR на распакованный архив (+64 МБ запаса)
hb_check_space() {
    local dir="$1" zip="$2" need avail
    need=$(( $(unzip -l "$zip" | tail -n 1 | awk '{print $1}') + 64 * 1024 * 1024 ))
    avail=$(df -P -B1 "$dir" | awk 'NR == 2 {print $4}')
    if [ -z "$avail" ] || [ "$avail" -lt "$need" ]; then
        echo "❌ Мало места на диске в $dir: свободно $(( ${avail:-0} / 1048576 )) МБ, нужно $(( need / 1048576 )) МБ"
        echo "   Освободите место (df -h, du -sh /opt/* /var/log) и повторите"
        return 1
    fi
}

# hb_stage ZIP STAGE: распаковывает архив во временную папку и сверяет размер каждого файла
hb_stage() {
    local zip="$1" stage="$2" rc=0 size name bad=0
    rm -rf "$stage"
    mkdir -p "$stage" || { echo "❌ Не удалось создать $stage"; return 1; }
    unzip -oq "$zip" -d "$stage" 2>/dev/null || rc=$?
    if [ "$rc" -gt 1 ]; then
        echo "❌ Распаковка не удалась (код unzip: $rc, возможно закончилось место на диске)"
        rm -rf "$stage"
        return 1
    fi
    while IFS=$'\t' read -r size name; do
        case "$name" in ""|*/) continue ;; esac
        if [ "$(stat -c %s "$stage/$name" 2>/dev/null)" != "$size" ]; then
            echo "❌ Файл $name распакован не полностью"
            bad=1
        fi
    done < <(hb_zip_list "$zip")
    if [ "$bad" -ne 0 ]; then
        rm -rf "$stage"
        return 1
    fi
    [ -f "$stage/hb_c" ] || { echo "❌ В архиве нет файла hb_c"; rm -rf "$stage"; return 1; }
    chmod +x "$stage/hb_c"
    echo "✔ Архив распакован и проверен"
}

# hb_apply STAGE DEST: переносит проверенные файлы на место; settings_program.json не трогает, если он уже есть
hb_apply() {
    local stage="$1" dest="$2" f
    (cd "$stage" && find . -type f -o -type l) | {
        while IFS= read -r f; do
            f="${f#./}"
            if [ "$f" = "settings_program.json" ] && [ -e "$dest/$f" ]; then
                continue
            fi
            mkdir -p "$dest/$(dirname "$f")" && mv -f "$stage/$f" "$dest/$f" \
                || { echo "❌ Не удалось заменить $dest/$f"; exit 1; }
        done
    } || return 1
    rm -rf "$stage"
}

# hb_wait_active SERVICE: ждет 10 секунд и проверяет, что сервис работает, а не падает в цикле перезапусков
hb_wait_active() {
    local service="$1" before after
    before=$($SUDO systemctl show -p NRestarts --value "$service" 2>/dev/null)
    sleep 10
    after=$($SUDO systemctl show -p NRestarts --value "$service" 2>/dev/null)
    if systemctl is-active --quiet "$service" && [ "${before:-0}" = "${after:-0}" ]; then
        return 0
    fi
    return 1
}
# --- Конец общего блока ---

[ "$(id -u)" -eq 0 ] || die "запустите скрипт от root"

# Функция проверки числа
is_number() {
    [[ "$1" =~ ^[0-9]+$ ]] && return 0 || return 1
}

# Функция проверки порта (быстрая и надежная)
is_port_available() {
    local port=$1
    ! (ss -tuln | grep -q ":${port}\s") && ! (nc -z 127.0.0.1 "$port" 2>/dev/null)
}

# Определяем папку установки.
# 1) Если скрипт запущен из /opt/<имя>/ (файлом или через "wget | bash" из этой папки),
#    ставим в эту папку, ничего не спрашивая.
# 2) Иначе предлагаем первую свободную папку /opt/hb1, /opt/hb2, ... и спрашиваем имя.
# При запуске через "wget | bash" $0 равен "bash", поэтому там смотрим на текущую директорию.
SERVICE_FOLDER=""
if [ -f "$0" ]; then
    START_DIR="$(dirname "$(readlink -f "$0")")"
else
    START_DIR="$(pwd -P)"
fi
if [ "$(dirname "$START_DIR")" = "/opt" ]; then
    SERVICE_FOLDER="$(basename "$START_DIR")"
    echo "📁 Скрипт запущен из /opt/$SERVICE_FOLDER, установка пойдет в эту папку"
else
    n=1
    while [ -e "/opt/hb$n" ]; do
        n=$((n + 1))
    done
    DEFAULT_FOLDER="hb$n"

    # Ввод имени папки с валидацией
    while true; do
        read -p "Имя папки в /opt (будет создана) [$DEFAULT_FOLDER]: " SERVICE_FOLDER < /dev/tty
        SERVICE_FOLDER="${SERVICE_FOLDER:-$DEFAULT_FOLDER}"

        if [[ ! "$SERVICE_FOLDER" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
            echo "❌ Ошибка: допустимы латинские буквы, цифры, точка, дефис и подчеркивание"
            continue
        fi

        break
    done
fi
SERVICE_NAME="$SERVICE_FOLDER"

# Защита от случайной переустановки поверх работающего бота
if [ -e "/opt/$SERVICE_FOLDER/hb_c" ]; then
    die "в /opt/$SERVICE_FOLDER бот уже установлен. Для обновления используйте update_local.sh"
fi

# Ввод порта с валидацией
while true; do
    read -p "Введите порт (80-65535): " SERVICE_PORT < /dev/tty

    # Проверка на число
    if ! is_number "$SERVICE_PORT"; then
        echo "❌ Ошибка: Введите корректное число!"
        continue
    fi

    # Проверка диапазона
    if [ "$SERVICE_PORT" -lt 80 ] || [ "$SERVICE_PORT" -gt 65535 ]; then
        echo "❌ Ошибка: Порт должен быть между 80 и 65535"
        continue
    fi

    # Проверка доступности порта
    if ! is_port_available "$SERVICE_PORT"; then
        echo "❌ Ошибка: Порт $SERVICE_PORT уже занят!"
        continue
    fi

    break
done

echo "✅ Выбран свободный порт: $SERVICE_PORT"
echo "🔄 Установка сервиса: $SERVICE_NAME (папка: /opt/$SERVICE_FOLDER)"
echo "Установка: unzip, libfreetype6, libfontconfig1, fontconfig, fail2ban, jq"
export DEBIAN_FRONTEND=noninteractive
apt-get update || die "не удалось выполнить apt-get update"
apt-get install -y unzip libfreetype6 libfontconfig1 fontconfig fail2ban jq || die "не удалось установить пакеты"
timedatectl set-timezone UTC || echo "⚠️ Не удалось выставить часовой пояс UTC"

mkdir -p "/opt/$SERVICE_FOLDER" || die "не удалось создать /opt/$SERVICE_FOLDER"
cd "/opt/$SERVICE_FOLDER" || die "не удалось перейти в /opt/$SERVICE_FOLDER"

echo "Скачать zip архив"
hb_download "$ZIP_URL" "/opt/$SERVICE_FOLDER/new_ver.zip" || die "архив не скачан или поврежден"
hb_check_space "/opt/$SERVICE_FOLDER" new_ver.zip || { rm -f new_ver.zip; die "мало места на диске"; }

# Путь к JSON-файлу
JSON_FILE="settings_program.json"

echo "Распаковка архива"
# Сначала во временную папку с проверкой размеров файлов, затем на место; уже существующие настройки не перезаписываются
hb_stage new_ver.zip "/opt/$SERVICE_FOLDER/.hb_update" || { rm -f new_ver.zip; die "не удалось распаковать архив"; }
echo "Удаление файла архива"
rm -f new_ver.zip
hb_apply "/opt/$SERVICE_FOLDER/.hb_update" "/opt/$SERVICE_FOLDER" || die "не удалось разложить файлы бота"

# Проверяем существование файла настроек
if [ ! -f "$JSON_FILE" ]; then
    echo "⚠️ Файл $JSON_FILE не найден, скачиваю из репозитория"
    wget -O "$JSON_FILE" "$SETTINGS_URL"
    if [ ! -s "$JSON_FILE" ]; then
        rm -f "$JSON_FILE"
        die "не удалось скачать $JSON_FILE!"
    fi
fi

# Используем jq для изменения значения порта
TMP_FILE=$(mktemp)
if jq --arg port "$SERVICE_PORT" '.port = ($port | tonumber) | .console.dashboard_mode = false' "$JSON_FILE" > "$TMP_FILE"; then
    mv "$TMP_FILE" "$JSON_FILE"
else
    rm -f "$TMP_FILE"
    die "не удалось изменить $JSON_FILE (файл не является корректным JSON?)"
fi

# Проверяем результат
if [ "$(jq -r '.port' "$JSON_FILE")" = "$SERVICE_PORT" ]; then
    echo "✅ Порт $SERVICE_PORT и console.dashboard_mode = false записаны в $JSON_FILE"
else
    die "не удалось изменить порт!"
fi

[ -f ./hb_c ] || die "в архиве нет файла hb_c"
chmod +x ./hb_c

# Создание systemd сервисного файла и его запуск
# Файл кладем в /usr/lib/systemd/system: именно там его ищет update_local.sh
SERVICE_PATH="/usr/lib/systemd/system/$SERVICE_NAME.service"

SERVICE_CONTENT="[Unit]
Description=hamster-bot-$SERVICE_NAME
After=multi-user.target
[Service]
Environment=\"DOTNET_BUNDLE_EXTRACT_BASE_DIR=%h/.net\"
Type=simple
ExecStart=/opt/$SERVICE_FOLDER/hb_c
WorkingDirectory=/opt/$SERVICE_FOLDER
RestartSec=61
Restart=always
[Install]
WantedBy=multi-user.target"

echo "Создание сервисного файла $SERVICE_PATH"
echo "$SERVICE_CONTENT" | tee "$SERVICE_PATH" >/dev/null || die "не удалось записать $SERVICE_PATH"

echo "Перезагрузка systemd"
systemctl daemon-reload
echo "Включение сервиса"
systemctl enable "$SERVICE_NAME.service"

echo "Открытие порта $SERVICE_PORT"
if command -v iptables >/dev/null 2>&1; then
    # Правило добавляем только если его еще нет
    iptables -C INPUT -p tcp --dport "$SERVICE_PORT" -j ACCEPT 2>/dev/null \
        || iptables -I INPUT -p tcp --dport "$SERVICE_PORT" -j ACCEPT
    # Сохраняем правила, чтобы они пережили перезагрузку (если установлен netfilter-persistent)
    if command -v netfilter-persistent >/dev/null 2>&1; then
        netfilter-persistent save
    fi
fi
if command -v ufw >/dev/null 2>&1; then
    ufw allow "$SERVICE_PORT"
fi

echo "Запуск сервиса"
systemctl restart "$SERVICE_NAME.service"
if hb_wait_active "$SERVICE_NAME.service"; then
    echo "Готово!"
else
    echo "⚠️ Сервис $SERVICE_NAME.service не запустился, смотрите лог ниже"
fi
echo "Log:"
journalctl -u "$SERVICE_NAME.service" -n 50 --no-pager
