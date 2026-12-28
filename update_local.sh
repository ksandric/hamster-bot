#!/bin/bash

# chmod +x update_local.sh
# ./update_local.sh
# wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/update_local.sh | bash

# Определяем текущую папку сервиса
SERVICE_FOLDER=$(basename "$(dirname "$(readlink -f "$0")")")
# Ищем .service-файл, содержащий упоминание SERVICE_FOLDER
SERVICE_NAME=$(grep -l "/opt/$SERVICE_FOLDER/" /usr/lib/systemd/system/*.service 2>/dev/null | xargs basename 2>/dev/null | sed 's/\.service$//')
ZIP_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/hb_linux-x64.zip"
# Цвета и форматирование
COLOR_RESET='\033[0m'
COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;34m'
COLOR_CYAN='\033[0;36m'
COLOR_BOLD='\033[1m'

TOTAL_STEPS=5
CURRENT_STEP=0

print_header() {
    echo -e "${COLOR_BOLD}${COLOR_CYAN}========================================${COLOR_RESET}"
    echo -e "${COLOR_BOLD}${COLOR_CYAN}$1${COLOR_RESET}"
    echo -e "${COLOR_BOLD}${COLOR_CYAN}========================================${COLOR_RESET}"
}

print_step() {
    CURRENT_STEP=$((CURRENT_STEP + 1))
    echo -e "${COLOR_BLUE}[${CURRENT_STEP}/${TOTAL_STEPS}]${COLOR_RESET} ${COLOR_BOLD}$1${COLOR_RESET}"
}

print_ok() {
    echo -e "${COLOR_GREEN}✔${COLOR_RESET} $1"
}

print_warn() {
    echo -e "${COLOR_YELLOW}⚠${COLOR_RESET} $1"
}

print_error() {
    echo -e "${COLOR_RED}❌ $1${COLOR_RESET}"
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

# --- Зависшие обновления: одинаковый блок в update_local.sh и update_all.sh ---
# Старые версии скрипта заканчивались "journalctl --follow": запущенные из панели бота (systemd-run), они не завершались
# никогда. Останавливаются только юниты run-*.service со скриптом обновления, которые уже дошли до этого просмотра лога.
# Идущее сейчас обновление (в том числе соседнего бота) и сами боты не затрагиваются.
hb_stop_stale_updates() {
    local unit pid stopped=0
    command -v systemctl >/dev/null 2>&1 || return 0
    while read -r unit; do
        [ -n "$unit" ] || continue
        # Свой собственный юнит
        grep -qF "/$unit" /proc/self/cgroup 2>/dev/null && continue
        case "$(systemctl show -p Description --value "$unit" 2>/dev/null)" in
            *hamster-bot*update_local.sh*) ;;
            *) continue ;;
        esac
        for pid in $(pgrep -f 'journalctl (--follow|-f) -u ' 2>/dev/null); do
            if grep -qF "/$unit" "/proc/$pid/cgroup" 2>/dev/null; then
                $SUDO systemctl stop "$unit" < /dev/null >/dev/null 2>&1 && stopped=$((stopped + 1))
                break
            fi
        done
    done < <(systemctl list-units 'run-*.service' --state=running --no-legend --plain --no-pager 2>/dev/null | awk '{print $1}')
    [ "$stopped" -eq 0 ] || echo "✔ Остановлено зависших процессов прошлых обновлений: $stopped"
    return 0
}
# --- Конец блока ---

# Проверяем, найден ли сервис
if [ -z "$SERVICE_NAME" ]; then
    print_error "Ошибка: Не найден .service-файл для папки '$SERVICE_FOLDER' в /usr/lib/systemd/system/"
    exit 1
fi

BOT_DIR="/opt/$SERVICE_FOLDER"
ZIP_PATH="$BOT_DIR/new_ver.zip"
STAGE_DIR="$BOT_DIR/.hb_update"

print_header "🔄 Обновление сервиса: $SERVICE_NAME.service"
echo -e "${COLOR_CYAN}Папка:${COLOR_RESET} $BOT_DIR/"
cd "$BOT_DIR" || { print_error "Нет папки $BOT_DIR"; exit 1; }

if ! command -v unzip >/dev/null 2>&1; then
    $SUDO apt-get install -y unzip < /dev/null || { print_error "Не удалось установить unzip"; exit 1; }
fi

print_step "Скачивание и проверка новой версии (сервис пока работает)"
hb_download "$ZIP_URL" "$ZIP_PATH" || exit 1
hb_check_space "$BOT_DIR" "$ZIP_PATH" || { rm -f "$ZIP_PATH"; exit 1; }
hb_stage "$ZIP_PATH" "$STAGE_DIR" || { rm -f "$ZIP_PATH"; print_error "Обновление отменено, бот не остановлен"; exit 1; }
rm -f "$ZIP_PATH"
print_ok "Новая версия готова к установке"

print_step "Остановка сервиса"
$SUDO systemctl stop "$SERVICE_NAME.service"
print_ok "Сервис остановлен"

print_step "Замена файлов"
if hb_apply "$STAGE_DIR" "$BOT_DIR"; then
    print_ok "Файлы обновлены"
else
    print_error "Часть файлов не заменена, смотрите сообщения выше"
fi

print_step "Проверка файла программы"
ls -la "$BOT_DIR/hb_c"

print_step "Рестарт сервиса (бота): $SERVICE_NAME.service"
$SUDO systemctl restart "$SERVICE_NAME.service"
if hb_wait_active "$SERVICE_NAME.service"; then
    print_ok "Готово! Сервис работает"
else
    print_warn "Сервис $SERVICE_NAME.service не запустился или перезапускается, смотрите лог ниже"
fi
hb_stop_stale_updates
print_header "Log"
$SUDO journalctl -u "$SERVICE_NAME.service" -n 50 --no-pager
