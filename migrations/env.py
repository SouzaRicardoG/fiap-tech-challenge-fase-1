import os
import sys
from logging.config import fileConfig

from sqlalchemy import engine_from_config
from sqlalchemy import pool

from alembic import context
from dotenv import load_dotenv

# --- AJUSTE DE PATH ---
# Adiciona o diretório pai (raiz do projeto) ao path para conseguir importar 'api'
# Como o env.py está em /migrations/env.py, subir um nível ('..') leva à raiz.
sys.path.append(os.path.join(os.path.dirname(__file__), '..'))

# --- IMPORTAÇÃO DA LÓGICA DO SEU PROJETO ---
# Importamos o engine já configurado (seja local ou cloud) e a flag
from api.core.db import Base, engine as db_engine, USE_CLOUD_SQL_AUTH_PROXY

# Carrega .env se existir (útil para rodar localmente)
load_dotenv()

config = context.config

# Configuração de Logging
if config.config_file_name is not None:
    fileConfig(config.config_file_name)

# Metadados para autogenerate
target_metadata = Base.metadata

def run_migrations_offline() -> None:
    """Run migrations in 'offline' mode."""
    # Tenta pegar URL do env, ou usa uma dummy se estiver no Cloud Run 
    # (Offline mode no Cloud Run é raro, mas prevenimos erro)
    url = os.getenv("DATABASE_URL", "postgresql://dummy:dummy@localhost/dummy")
    
    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )

    with context.begin_transaction():
        context.run_migrations()

def run_migrations_online() -> None:
    """Run migrations in 'online' mode."""
    
    # --- O PULO DO GATO ---
    # Aqui decidimos qual Engine usar
    
    if USE_CLOUD_SQL_AUTH_PROXY:
        # CENÁRIO CLOUD RUN:
        # Usamos o engine que já tem o Google Connector configurado no db.py
        connectable = db_engine
    else:
        # CENÁRIO LOCAL (Docker Compose):
        # Usamos a lógica padrão do Alembic lendo DATABASE_URL
        
        # Garante que a URL do .env seja injetada na config do Alembic
        db_url = os.getenv("DATABASE_URL")
        if db_url:
            config.set_main_option("sqlalchemy.url", db_url)
            
        connectable = engine_from_config(
            config.get_section(config.config_ini_section, {}),
            prefix="sqlalchemy.",
            poolclass=pool.NullPool,
        )

    with connectable.connect() as connection:
        context.configure(
            connection=connection, 
            target_metadata=target_metadata
        )

        with context.begin_transaction():
            context.run_migrations()

if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()