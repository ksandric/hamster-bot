#!/bin/bash

# chmod +x hb_install.sh
# ./hb_install.sh
# wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/hb_install.sh | bash

set -u

SERVICE_NAME="hamster-bot_1"
SERVICE_FOLDER="hb"
SERVICE_PORT="80"

ZIP_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/hb_linux-x64.zip"
SETTINGS_URL="https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/settings_program.json"

die() {
    echo "❌ Ошибка: $1"
    exit 1
}

[ "$(id -u)" -eq 0 ] || die "запустите скрипт от root"

# Защита от случайной переустановки поверх работающего бота
if [ -e "/opt/$SERVICE_FOLDER/hb_c" ]; then
    die "в /opt/$SERVICE_FOLDER бот уже установлен. Для обновления используйте update_local.sh"
fi

echo "Начало установки бота /opt/$SERVICE_FOLDER"

echo "Установка: unzip, libfreetype6, libfontconfig1, fontconfig, fail2ban, jq"
export DEBIAN_FRONTEND=noninteractive
apt-get update || die "не удалось выполнить apt-get update"
apt-get install -y unzip libfreetype6 libfontconfig1 fontconfig fail2ban jq || die "не удалось установить пакеты"
timedatectl set-timezone UTC || echo "⚠️ Не удалось выставить часовой пояс UTC"

mkdir -p "/opt/$SERVICE_FOLDER" || die "не удалось создать /opt/$SERVICE_FOLDER"
cd "/opt/$SERVICE_FOLDER" || die "не удалось перейти в /opt/$SERVICE_FOLDER"

echo "Скачать zip архив"
wget -O new_ver.zip "$ZIP_URL" || die "не удалось скачать архив"
unzip -tq new_ver.zip >/dev/null 2>&1 || { rm -f new_ver.zip; die "скачанный архив поврежден"; }

# Путь к JSON-файлу
JSON_FILE="settings_program.json"

echo "Распаковка архива"
# Уже существующие настройки не перезаписываем
UNZIP_EXCLUDE=()
if [ -f "$JSON_FILE" ]; then
    UNZIP_EXCLUDE=(-x "$JSON_FILE")
fi
# Коды 1 (предупреждения) и 11 (исключенный файл не найден в архиве) не считаем ошибкой
UNZIP_RC=0
unzip -o new_ver.zip ${UNZIP_EXCLUDE[@]+"${UNZIP_EXCLUDE[@]}"} || UNZIP_RC=$?
if [ "$UNZIP_RC" -ne 0 ] && [ "$UNZIP_RC" -ne 1 ] && [ "$UNZIP_RC" -ne 11 ]; then
    rm -f new_ver.zip
    die "не удалось распаковать архив (код unzip: $UNZIP_RC)"
fi
echo "Удаление файла архива"
rm -f new_ver.zip

# Проверяем существование файла настроек
if [ ! -f "$JSON_FILE" ]; then
    echo "⚠️ Файл $JSON_FILE не найден, скачиваю из репозитория"
    wget -O "$JSON_FILE" "$SETTINGS_URL"
    if [ ! -s "$JSON_FILE" ]; then
        rm -f "$JSON_FILE"
        die "не удалось скачать $JSON_FILE!"
    fi
fi

# Записываем порт и отключаем dashboard_mode (как в install_local.sh)
TMP_FILE=$(mktemp)
if jq --arg port "$SERVICE_PORT" '.port = ($port | tonumber) | .console.dashboard_mode = false' "$JSON_FILE" > "$TMP_FILE"; then
    mv "$TMP_FILE" "$JSON_FILE"
else
    rm -f "$TMP_FILE"
    die "не удалось изменить $JSON_FILE (файл не является корректным JSON?)"
fi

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
After=network-online.target
Wants=network-online.target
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
sleep 3
if systemctl is-active --quiet "$SERVICE_NAME.service"; then
    echo "Готово!"
else
    echo "⚠️ Сервис $SERVICE_NAME.service не запустился, смотрите лог ниже"
fi
echo "Log:"
journalctl -u "$SERVICE_NAME.service" -n 50 --no-pager
