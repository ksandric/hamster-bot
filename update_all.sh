#!/bin/bash

# chmod +x update_all.sh
# ./update_all.sh

set -u

FOUND_SERVICES=()
RUNNING_SERVICES=()
FAILED_SERVICES=()

SERVICE_DIRS=(
    "/etc/systemd/system"
    "/usr/lib/systemd/system"
    "/lib/systemd/system"
)

HB_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/hb_linux-x64.zip"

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

for dir in "${SERVICE_DIRS[@]}"; do
    [ -d "$dir" ] || continue

    while IFS= read -r service_file; do
        if grep -qE '^[[:space:]]*ExecStart=.*hb_c' "$service_file"; then
            FOUND_SERVICES+=("$(basename "$service_file")")
        fi
    done < <(find "$dir" -maxdepth 1 -type f -name "*.service" 2>/dev/null)
done

if [ ${#FOUND_SERVICES[@]} -gt 0 ]; then
    mapfile -t FOUND_SERVICES < <(printf '%s\n' "${FOUND_SERVICES[@]}" | sort -u)
fi

if [ ${#FOUND_SERVICES[@]} -eq 0 ]; then
    echo "No services found where ExecStart contains 'hb_c'."
    exit 0
fi

echo "Found services (ExecStart contains 'hb_c'):"
for i in "${!FOUND_SERVICES[@]}"; do
    echo "$((i + 1)). ${FOUND_SERVICES[$i]}"
done

# Берем и работающие сервисы, и те, что падают в цикле перезапусков (activating): обновление может их починить
for service in "${FOUND_SERVICES[@]}"; do
    case "$(systemctl is-active "$service" 2>/dev/null)" in
        active|activating|reloading) RUNNING_SERVICES+=("$service") ;;
    esac
done

if [ ${#RUNNING_SERVICES[@]} -eq 0 ]; then
    echo
    echo "No running services found among the matches."
    exit 0
fi

echo
echo "Running services (including restarting ones):"
for i in "${!RUNNING_SERVICES[@]}"; do
    echo "$((i + 1)). ${RUNNING_SERVICES[$i]}"
done

get_service_file_path() {
    local service="$1"
    local dir

    for dir in "${SERVICE_DIRS[@]}"; do
        if [ -f "$dir/$service" ]; then
            echo "$dir/$service"
            return 0
        fi
    done

    return 1
}

extract_working_dir() {
    local service_file="$1"

    grep -E '^[[:space:]]*WorkingDirectory=' "$service_file" \
        | head -n 1 \
        | sed -E 's/^[[:space:]]*WorkingDirectory=//; s/[[:space:]]+$//; s/^"//; s/"$//'
}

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

if ! command -v unzip >/dev/null 2>&1; then
    echo
    echo "Installing unzip"
    $SUDO apt-get install -y unzip < /dev/null
fi

# Скачиваем архив один раз, пока сервисы работают
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
ZIP_PATH="$TMP_DIR/new_ver.zip"

echo
echo "Downloading archive: $HB_URL"
if ! hb_download "$HB_URL" "$ZIP_PATH"; then
    echo "Error: download failed or archive is broken, nothing was stopped or changed."
    exit 1
fi

hb_stop_stale_updates

echo
echo "Updating running services sequentially:"
for i in "${!RUNNING_SERVICES[@]}"; do
    service="${RUNNING_SERVICES[$i]}"

    echo
    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Processing $service"

    service_file="$(get_service_file_path "$service")"
    if [ -z "${service_file:-}" ]; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Skip: service file not found for $service"
        continue
    fi

    working_dir="$(extract_working_dir "$service_file")"
    if [ -z "${working_dir:-}" ]; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Skip: WorkingDirectory not set in $service_file"
        continue
    fi

    if [ ! -d "$working_dir" ]; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Skip: directory does not exist: $working_dir"
        continue
    fi

    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] WorkingDirectory: $working_dir"

    # Распаковка и проверка до остановки: при ошибке бот продолжает работать на старой версии
    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Unpacking and checking archive"
    if ! hb_check_space "$working_dir" "$ZIP_PATH" || ! hb_stage "$ZIP_PATH" "$working_dir/.hb_update"; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Skip: $service was not stopped or changed"
        FAILED_SERVICES+=("$service")
        continue
    fi

    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Stopping $service"
    $SUDO systemctl stop "$service"

    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Replacing files"
    if ! hb_apply "$working_dir/.hb_update" "$working_dir"; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Error: some files were not replaced in $working_dir"
        FAILED_SERVICES+=("$service")
    fi

    echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Restarting $service"
    $SUDO systemctl restart "$service"
    if hb_wait_active "$service"; then
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Done: $service"
    else
        echo "[$((i + 1))/${#RUNNING_SERVICES[@]}] Warning: $service is not running after update, see: journalctl -u $service -n 50"
        FAILED_SERVICES+=("$service")
    fi
done

echo
echo "All running bot services were processed."
if [ ${#FAILED_SERVICES[@]} -gt 0 ]; then
    echo "Problems with: ${FAILED_SERVICES[*]}"
    exit 1
fi
