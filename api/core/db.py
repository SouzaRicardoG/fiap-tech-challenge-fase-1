import os
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base
from google.cloud.sql.connector import Connector, IPTypes

# Configurações
INSTANCE_CONNECTION_NAME = os.getenv("INSTANCE_CONNECTION_NAME") # Ex: project:region:instance
DB_USER = os.getenv("DB_USER", "postgres") # No Cloud SQL usando IAM, seria o email da Service Account
DB_PASS = os.getenv("DB_PASS", "password") # Usado apenas localmente ou sem IAM
DB_NAME = os.getenv("DB_NAME", "tech_challenge")
USE_CLOUD_SQL_AUTH_PROXY = os.getenv("USE_CLOUD_SQL_AUTH_PROXY", "False").lower() == "true"

def getconn():
    """
    Função auxiliar para o Connector criar a conexão socket.
    """
    with Connector() as connector:
        conn = connector.connect(
            INSTANCE_CONNECTION_NAME,
            "pg8000",
            user=DB_USER,
            password=DB_PASS,
            db=DB_NAME,
            ip_type=IPTypes.PRIVATE,  # Ou PRIVATE se estiver na mesma VPC
        )
        return conn

# Lógica Híbrida: Nuvem vs Local
if USE_CLOUD_SQL_AUTH_PROXY:
    # Modo Cloud Run (Usando o Connector)
    # Criamos o engine passando a função criadora de conexão
    engine = create_engine(
        "postgresql+pg8000://",
        creator=getconn,
    )
else:
    # Modo Local (Docker Compose padrão com DATABASE_URL)
    DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://postgres:postgres@db/tech_challenge")
    engine = create_engine(DATABASE_URL)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# Importar modelos para o init_db reconhecer
from api.models import users, books, prediction_log

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def init_db():
    # Cria as tabelas se não existirem
    Base.metadata.create_all(bind=engine)