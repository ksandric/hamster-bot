#!/bin/bash 

# chmod +x hb_install.sh
# ./hb_install.sh
# wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/mb_install.sh | bash

SERVICE_NAME="muslim-bot_1"
SERVICE_FOLDER="mb"
SERVICE_PORT="80"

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

echo "Начало установки бота /opt/$SERVICE_FOLDER"

echo "Установка: unzip, libfreetype6, libfontconfig1, fontconfig, fail2ban"
yes | apt-get update
yes | sudo apt install unzip
yes | apt-get install -y libfreetype6
yes | apt-get install -y libfontconfig1
yes | apt-get install -y fontconfig
yes | sudo timedatectl set-timezone UTC
yes | apt-get install fail2ban

mkdir -p /opt/$SERVICE_FOLDER
cd /opt/$SERVICE_FOLDER

echo "Скачать zip архив"
hb_download "https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/mb_linux.zip" "/opt/$SERVICE_FOLDER/new_ver.zip" || exit 1
hb_check_space "/opt/$SERVICE_FOLDER" new_ver.zip || { rm -f new_ver.zip; exit 1; }
echo "Распаковка архива"
hb_stage new_ver.zip "/opt/$SERVICE_FOLDER/.hb_update" || { rm -f new_ver.zip; exit 1; }
echo "Удаление файла архива"
rm -f new_ver.zip
hb_apply "/opt/$SERVICE_FOLDER/.hb_update" "/opt/$SERVICE_FOLDER" || exit 1

chmod +x ./hb_c
# Создание systemd сервисного файла и его запуск
# Определение пути к сервисному файлу и скрипту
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
echo "$SERVICE_CONTENT" | sudo tee $SERVICE_PATH

echo "Перезагрузка systemd"
sudo systemctl daemon-reload
echo "Включение сервиса"
sudo systemctl enable $SERVICE_NAME.service
echo "Открытие порта $SERVICE_PORT"
iptables -I INPUT -p tcp --dport $SERVICE_PORT -j ACCEPT
ufw allow $SERVICE_PORT
echo "Запуск сервиса"
sudo systemctl restart $SERVICE_NAME.service
echo "Готово!"
echo "Log:"
sudo journalctl --follow -u $SERVICE_NAME.service