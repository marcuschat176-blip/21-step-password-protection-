#!/bin/bash
# secure-edit.sh — железобетонная защита для важных файлов
#
# Использование: ./secure-edit.sh <файл> <пароль> <действие> [содержимое]
#   действие: show | append | clear | delete
#
# ⚠️ show и append — без пароля (append только для дополнения)
# ⚠️ clear и delete — требуют пароль
#
# Пароль хранится как sha256 хеш в .credentials/password-hash.txt

set -euo pipefail

WORKSPACE="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}"
HASH_FILE="$WORKSPACE/.credentials/password-hash.txt"

# ⚠️ ОТРЕДАКТИРУЙТЕ этот список — укажите пути к вашим защищаемым файлам
ALLOWED_FILES=(
    "$WORKSPACE/MEMORY.md"
    "$WORKSPACE/notes/*.md"
)

# Парсинг аргументов
if [ $# -lt 3 ]; then
    echo "Использование: $0 <файл> <пароль> <действие> [содержимое]"
    echo "  действия: show, append, clear, delete"
    echo "  пароль нужен только для clear и delete"
    exit 1
fi

FILE="$1"
PASS="$2"
ACTION="$3"
CONTENT="${4:-}"

# Проверка что файл в белом списке (с поддержкой glob)
ALLOWED=false
for pattern in "${ALLOWED_FILES[@]}"; do
    # Проверка: является ли pattern glob-шаблоном
    if [[ "$pattern" == *"*"* ]]; then
        # glob pattern
        dir=$(dirname "$pattern")
        base=$(basename "$pattern")
        if [ -d "$dir" ]; then
            for f in "$dir"/$base; do
                if [ "$f" = "$FILE" ]; then
                    ALLOWED=true
                    break 2
                fi
            done
        fi
    else
        if [ "$FILE" = "$pattern" ]; then
            ALLOWED=true
            break
        fi
    fi
done

if [ "$ALLOWED" = false ]; then
    echo "❌ Файл не в списке защищённых"
    exit 1
fi

# Проверка пароля ТОЛЬКО для опасных действий
if [ "$ACTION" = "clear" ] || [ "$ACTION" = "delete" ]; then
    if [ ! -f "$HASH_FILE" ]; then
        echo "❌ Пароль не установлен. Сначала запустите install.sh"
        exit 1
    fi

    STORED_HASH=$(cat "$HASH_FILE" | tr -d ' \n')
    INPUT_HASH=$(echo -n "$PASS" | sha256sum | cut -d' ' -f1)

    if [ "$INPUT_HASH" != "$STORED_HASH" ]; then
        echo "❌ Неверный пароль"
        exit 1
    fi
fi

# Снимаем immutable (если установлен) — игнорируем ошибку если флага нет
chattr -i "$FILE" 2>/dev/null || true

# Выполнение действия
case "$ACTION" in
    show)
        cat "$FILE"
        ;;
    clear)
        printf "%s" "$CONTENT" > "$FILE"
        echo "✅ Файл обновлён"
        ;;
    append)
        printf "%s\n" "$CONTENT" >> "$FILE"
        echo "✅ Строка добавлена"
        ;;
    delete)
        echo "⛔ delete пока не реализован — используйте clear для замены всего файла"
        ;;
    *)
        chattr +i "$FILE" 2>/dev/null || true
        echo "❌ Неизвестное действие: $ACTION"
        exit 1
        ;;
esac

# Ставим immutable обратно (игнорируем ошибку если нет доступа)
chattr +i "$FILE" 2>/dev/null || echo "⚠️  Не удалось установить immutable (без sudo?)"
echo "🔒 Файл закрыт"
