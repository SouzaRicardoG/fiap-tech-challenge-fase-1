FROM python:3.12-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1

# Instala dependências do sistema necessárias para psycopg2 e pg_isready
RUN apt-get update && apt-get install -y \
    libpq-dev \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copia e instala dependências Python
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copia o código da aplicação
COPY . .

# Expõe a porta da aplicação
EXPOSE 8080

# Copia scripts de inicialização
# COPY entrypoint.sh /entrypoint.sh
# RUN chmod +x /entrypoint.sh 
COPY start.sh /start.sh
RUN chmod +x /start.sh

# Comando padrão: start.sh (usado no Render)
# Para docker-compose local, sobrescrevemos com entrypoint.sh
# Executa alembic e depois inicia o servidor, tudo em um comando só linux-native
CMD ["sh", "-c", "alembic upgrade head && uvicorn main:app --host 0.0.0.0 --port ${PORT:-8080}"]

