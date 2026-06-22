#!/bin/bash
# install.sh — установка 21-step-password-protocol
# Запрашивает пароль и сохраняет sha256 хеш

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}"
CREDENTIALS_DIR="$WORKSPACE/.credentials"

echo "🔐 21-Step Password Protection — установка"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Проверка что скрипты доступны
if [ ! -f "$SCRIPT_DIR/scripts/secure-edit.sh" ]; then
    echo "❌ Не найден scripts/secure-edit.sh"
    exit 1
fi

# Запрос пароля
echo "Придумайте пароль для защиты данных."
echo "Агент НИКОГДА не узнает ваш пароль — только его sha256 хеш."
echo ""

read -s -p "🔑 Введите пароль: " PASS1
echo ""
read -s -p "🔑 Подтвердите пароль: " PASS2
echo ""

if [ "$PASS1" != "$PASS2" ]; then
    echo "❌ Пароли не совпадают."
    exit 1
fi

if [ -z "$PASS1" ]; then
    echo "❌ Пароль не может быть пустым."
    exit 1
fi

# Хеширование и сохранение
mkdir -p "$CREDENTIALS_DIR"
echo -n "$PASS1" | sha256sum | cut -d' ' -f1 > "$CREDENTIALS_DIR/password-hash.txt"
chmod 600 "$CREDENTIALS_DIR/password-hash.txt"

echo ""
echo "✅ Пароль сохранён (sha256 хеш в $CREDENTIALS_DIR/password-hash.txt)"
echo ""

# Настройка secure-edit.sh
echo "⚙️ Настройка secure-edit.sh..."
echo "   Отредактируйте ALLOWED_FILES в $WORKSPACE/scripts/secure-edit.sh"
echo "   Укажите пути к защищаемым файлам (MEMORY.md, notes/*.md и т.д.)"
echo ""

# Настройка immutable
echo "🔒 Вопрос: установить флаг immutable на MEMORY.md?"
echo "   Это предотвращает прямое редактирование в обход secure-edit.sh"
echo "   Для снятия: sudo chattr -i <файл>"
read -p "   Установить? (y/N): " IMMUTABLE_ANSWER

if [ "$IMMUTABLE_ANSWER" = "y" ] || [ "$IMMUTABLE_ANSWER" = "Y" ]; then
    echo ""
    echo "⚠️  Нужны права root или sudo для chattr:"
    if [ -f "$WORKSPACE/MEMORY.md" ]; then
        sudo chattr +i "$WORKSPACE/MEMORY.md" 2>/dev/null || {
            echo "   ❌ Не удалось установить immutable (нужен sudo)"
            echo "   Выполните вручную: sudo chattr +i $WORKSPACE/MEMORY.md"
        }
    fi
    
    # Также для notes, если существуют
    NOTES_DIR="$WORKSPACE/notes"
    if [ -d "$NOTES_DIR" ]; then
        for f in "$NOTES_DIR"/*.md; do
            if [ -f "$f" ]; then
                sudo chattr +i "$f" 2>/dev/null || true
            fi
        done
    fi
fi

echo ""
echo "✅ Установка завершена!"
echo ""
echo "📖 Что дальше:"
echo "   1. Добавьте триггеры в AGENTS.md (см. SKILL.md)"
echo "   2. Добавьте правило в SOUL.md (см. SKILL.md)"
echo "   3. Проверьте ALLOWED_FILES в scripts/secure-edit.sh"
echo ""