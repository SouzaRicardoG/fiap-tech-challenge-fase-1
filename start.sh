#!/bin/bash
set -e

echo "🚀 Iniciando aplicação no Cloud Run..."

# O Cloud Run injeta a variável PORT (geralmente 8080). Se não, usa 8000.
PORT=${PORT:-8080}

# Migrações:
echo "📦 Tentando executar migrações do banco de dados..."
alembic upgrade head || echo "⚠️ Falha nas migrações automáticas. Continuando..."

# Inicia o servidor
echo "✅ Iniciando servidor FastAPI na porta $PORT..."
exec uvicorn main:app --host 0.0.0.0 --port $PORT