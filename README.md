# Tech Challenge - Fase 1 - Deploy Google Cloud

API desenvolvida com FastAPI e PostgreSQL para o Tech Challenge da FIAP. 
Para disponibilizar As APIs e o Dashboard utilizamos o Cloud Run - Solução Geranciada de containers. 
Como banco de Dados, utilizamos o Cloud SQL for PostegreSQL - Solução gerenciada de Banco de Dados.

** Importante, ao utilizar a aplicação a primeira vez, ela pode demorar para responder, uma vez que o Cloud Run esta configurado para desligar o container quando não ha requisição.

## Integrantes do grupo:

### Integrantes do Grupo

| Nome | E-mail | Perfil Profissional |
| :--- | :--- | :---: |
| **Doglas Parise** | [doglasparise@gmail.com](mailto:doglasparise@gmail.com) | [🔗 Skills Google](https://www.skills.google/public_profiles/c73ebebd-15ad-4883-97f3-02551573d9b9) |
| **Mariana Teixeira Dornelles Parise** | [m.dornelles19@gmail.com](mailto:m.dornelles19@gmail.com) | [🔗 Skills Google](https://www.skills.google/public_profiles/c71a2add-704b-450f-9eba-2ebb17f39191) |
| **Ricardo Gomes de Souza** | [ricardo_g_souza@yahoo.com](mailto:ricardo_g_souza@yahoo.com) | [🔗 Skills Google](https://www.skills.google/public_profiles/3f78cef1-fb4a-4d92-9eef-f03c1c7df021) |
| **Silvio José Meirelles** | [professorsilviomeireles@gmail.com](mailto:professorsilviomeireles@gmail.com) | - |

## Vídeo de apresentação
[Link para vídeo de apresentação](https://youtu.be/_IeboziIPKM?si=3FDX4B64DVHsWmoW)

## Documento arquitetural
[📄 Plano Arquitetural - FIAP Tech Challenge Fase 1](https://github.com/FIAP-8MLET-GRUPO-4/fiap-tech-challenge-fase-1/blob/ef6b432cab7e7977a511730e3acb9f7c56b9275a/docs/FIAP-TECH-CHALLANGE-1-PLANO-ARQUITETURAL.pdf)

## Deploy no Google Cloud
[Deploy da API (Swagger/OpenAPI)](https://api-tech-service-1032980404468.us-central1.run.app)

[Deploy do Dasboard](https://dashboard-tech-1032980404468.us-central1.run.app)

### Pré-requisitos

### Criar conta no Google Cloud.
Siga o video tutorial para criar uma conta com $300 gratuitos.
- [Tutorial](https://www.youtube.com/watch?v=60JwkfQjRmE)

### Acessar a Console do Google Cloud
1. Acesse o link da Console do Google e faça login: https://console.cloud.google.com/

2. 👉Clique em Ativar o Cloud Shell na parte de cima do console do Google Cloud (é o ícone em forma de terminal na parte de cima do painel do Cloud Shell)
https://github.com/SouzaRicardoG/fiap-tech-challenge-fase-1/blob/main/docs/03-01-cloud-shell_856.png

Sera aberto um terminal linux.

## Deploy da API no Cloud Run

Siga os passos a seguir no Terminal do Cloud Shell:

1. 👉💻 Clone o projeto fiap-tech-challenge-fase-1 do GitHub:
```bash
git clone https://github.com/SouzaRicardoG/fiap-tech-challenge-fase-1.git
cd fiap-tech-challenge-fase-1
```

2. 👉💻 Execute o comando a seguir para ativar as APIs do Google Cloud necessárias:
- Esta operação pode demorar alguns minutos para concluir!
```bash
gcloud services enable  servicenetworking.googleapis.com \
   compute.googleapis.com \
   cloudbuild.googleapis.com \
   artifactregistry.googleapis.com \
   sqladmin.googleapis.com \
   run.googleapis.com
```

3. 👉💻 Defina todas as variáveis de ambiente necessárias:
```bash
export PROJECT_ID=$(gcloud config get project)
export PROJECT_NUMBER=$(gcloud projects describe ${PROJECT_ID} --format="value(projectNumber)")
export REGION="us-central1"
export DB_INSTANCE_NAME="tech-db-instance"
export DB_NAME="tech_challenge"
export DB_USER="tech-user"
export DB_PASS="techuser123" # Senha do usuário do banco
export BUCKET_NAME="${PROJECT_ID}-ml-models"
export SERVICE_NAME="api-tech-service"
export REPO_NAME="tech-repo"
export SERVICE_NAME_DASH="dashboard-tech"
export IMAGE_URL_DASH="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO_NAME/$SERVICE_NAME_DASH:v1"

```

4. 👉💻 Vamos reservar um bloco de IPs para CloudSQL:
```bash
gcloud compute addresses create google-managed-services-default \
    --global \
    --purpose=VPC_PEERING \
    --prefix-length=16 \
    --description="Peering for Google Cloud SQL" \
    --network=default
```

5. 👉💻 Vamos criar a conexão de serviço:
```bash
gcloud services vpc-peerings connect \
    --service=servicenetworking.googleapis.com \
    --ranges=google-managed-services-default \
    --network=default
```

6. 👉💻 Vamos cria o storage:
```bash
gcloud storage buckets create gs://$BUCKET_NAME --location=$REGION
```

7. 👉💻 Vamos criar instância CloudSQL (pode demorar uns minutos):
- Esta operação pode demorar alguns minutos para concluir!
```bash
gcloud sql instances create $DB_INSTANCE_NAME \
    --database-version=POSTGRES_17 \
    --tier=db-g1-small \
    --region=$REGION \
    --edition=enterprise \
    --no-assign-ip \
    --network=default \
    --no-storage-auto-increase \
    --no-retain-backups-on-delete
```

8. 👉💻 Vamos criar o banco de dados dentro da instância:
```bash
gcloud sql databases create $DB_NAME --instance=$DB_INSTANCE_NAME
```

9. 👉💻 Vamos Criar Usuário de banco (Autenticação Nativa por enquanto, para simplificar o Connector):
```bash
gcloud sql users create $DB_USER \
    --instance=$DB_INSTANCE_NAME \
    --password=$DB_PASS
```

10. 👉💻 Vamos dar as permissões necessarias para as service accounts:
- Esta operação pode demorar alguns minutos para concluir!
- Após a execução da ultima permissão, aguardar uns 2 minutos para continuar o tutorial - para dar tempo de propagar todas as permissões.
```bash
# Dar permissão de Storage Admin (ou Object Admin) para a conta de serviço default
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/storage.objectAdmin"

# Dar permissão de Cloud SQL Client
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/cloudsql.client"
	
# Dar permissão de Storage Admin (ou Object Admin) para a conta de serviço default
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/storage.objectAdmin"

# Dar permissão de Cloud SQL Client
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/cloudsql.client"

# Permissão para a conta de serviço do Cloud Build (A padrão)
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
    --role="roles/artifactregistry.writer"

# Permissão para a conta de serviço Compute Engine (Safety net - Garantia)
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/artifactregistry.writer"

# Permissão de Admin do Artifact Registry para garantir (temporário para destravar)
gcloud projects add-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
    --role="roles/artifactregistry.admin"
```

11. 👉💻 Vamos pega a Conection Name do CloudSQL:
```bash
export INSTANCE_CONNECTION_NAME=$(gcloud sql instances describe tech-db-instance --format="value(connectionName)")
```

12. 👉💻 # Vamos criar repositório Docker no Artifacts Repositories:
```bash
gcloud artifacts repositories create $REPO_NAME --repository-format=docker --location=$REGION
```

13. 👉💻 Vamos fazer o Build e Push da imagem:
```bash
gcloud builds submit --tag $REGION-docker.pkg.dev/$PROJECT_ID/$REPO_NAME/$SERVICE_NAME:v1 . --project=$PROJECT_ID
```

14. 👉💻 Vamos gerar uma chave aleatória para o JWT:
```bash
export SECRET_KEY=$(openssl rand -hex 32)
echo "Sua Secret Key gerada: $SECRET_KEY"
```

15. 👉💻 Vamos pegar endereço da imagem:
```bash
export IMAGE_URL="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO_NAME/$SERVICE_NAME:v1"
echo $IMAGE_URL
```

16. 👉💻 Vamos fazer o deploy da imagem no Cloud Run:
```bash
gcloud run deploy $SERVICE_NAME \
    --image $IMAGE_URL \
    --platform managed \
    --region $REGION \
    --allow-unauthenticated \
    --add-cloudsql-instances $INSTANCE_CONNECTION_NAME \
    --network default \
    --set-env-vars "INSTANCE_CONNECTION_NAME=$INSTANCE_CONNECTION_NAME" \
    --set-env-vars "DB_USER=$DB_USER" \
    --set-env-vars "DB_PASS=$DB_PASS" \
    --set-env-vars "DB_NAME=$DB_NAME" \
    --set-env-vars "USE_CLOUD_SQL_AUTH_PROXY=True" \
    --set-env-vars "GCS_BUCKET_NAME=$BUCKET_NAME" \
    --set-env-vars "SECRET_KEY=$SECRET_KEY" \
    --set-env-vars "LOG_LEVEL=INFO" \
    --set-env-vars "PYTHONUNBUFFERED=1"
```

17. 👉💻 Vamos pegar a URL da API que foi gerado pelo Cloud Run (Esta é a URL que voce pode usar no Browser):
```bash
export API_URL=$(gcloud run services describe $SERVICE_NAME --region $REGION --format 'value(status.url)')
echo $API_URL
```

## Deploy do Dashboard

18. 👉💻 Vamos fazer o Build e push da imagem do Dashboard:
```bash
gcloud builds submit --config cloudbuild.dashboard.yaml --substitutions=_IMAGE_TAG=$IMAGE_URL_DASH .
```

19. 👉💻 Vamos fazer o deploy no Cloud Run:
```bash
# 
gcloud run deploy $SERVICE_NAME_DASH \
    --image $IMAGE_URL_DASH \
    --platform managed \
    --region $REGION \
    --allow-unauthenticated \
    --set-env-vars "API_METRICS_URL=$API_URL/metrics"
```

20. 👉💻 Vamos pega a URL do Dashboard:
```bash
export DASH_URL=$(gcloud run services describe $SERVICE_NAME_DASH --region $REGION --format 'value(status.url)')
echo $DASH_URL
```

## Excluir os recursos e limpar o ambiente
Se desejar excluir os recursos criados, seguir os passos a seguir para fazer um limpeza completa de todos os recursos que criamos.

01. 👉💻 Faça login na console:
```bash
gcloud auth login
```

02. 👉💻 Mudar a permissão do script de limpeza:
```bash
cd ~/fiap-tech-challenge-fase-1
chmod 755 cleanup.sh
```

03. 👉💻 Executar script de limpeza:
```bash
./cleanup.sh
```

## Links de Acesso

- **API**: $API_URL
- **Documentação Swagger**: $API_URL/docs
- **Documentação ReDoc**: $API_URL/redoc
- **Dashboard**: $DASH_URL

## Scrapping

Para iniciar o scraper pela API, é necessario autenticação, pelo swagger:

1. Crie o usuario administrador
2. Faça login e obtenha um token
3. No botão de autenticação do swagger, insira o token
4. No campo de limit, insira o limite de livros
5. Execute a rota POST /scraper/run

```bash
curl -X 'POST' \
  '$API_URL/scraper/run' \
  -H 'accept: application/json' \
  -H 'Authorization: Bearer [YOUR_TOKEN]' \
  -d ''
```

## Monitoramento & Analytics

A aplicação possui monitoramento nativo com Prometheus e dashboard em Streamlit.

- Logs estruturados em JSON para todas as requisições
- Métricas de performance expostas em `/metrics`
- Dashboard em Streamlit consumindo métricas em tempo real


### Dashboard
Acesse seu dashboard em $DASH_URL

### Monitoramento

- **Health Check**: `/api/v1/health`
- **Métricas**: `/metrics` (Prometheus)
- **Logs**: Disponíveis no Cloud Logging da console do Google Cloud


## Estrutura do Projeto

```
.
├── api/
│   ├── core/
│   │   └── db.py          # Configuração do banco de dados
│   └── models/
│       ├── books.py       # Modelo de livros
│       └── users.py       # Modelo de usuários
├── data/                  # Dados do projeto
├── docs/                  # Documentação
├── scripts/               # Scripts auxiliares
├── tests/                 # Testes
├── main.py                # Ponto de entrada da aplicação
├── requirements.txt       # Dependências Python
├── Dockerfile             # Configuração do container da API
├── docker-compose.yml     # Orquestração dos containers
└── .env.example           # Template de variáveis de ambiente
```

## Tecnologias Core

- **FastAPI** - Framework web
- **SQLAlchemy** - ORM
- **PostgreSQL 17** - Banco de dados
- **Docker** - Containerização
- **Uvicorn** - Servidor ASGI

## Tecnologias Google Cloud

- **Cloud Run** - É uma plataforma de serviço totalmente gerenciada que permite executar seu código diretamente na infraestrutura escalável do Google.
- **CloudSQL** - O Cloud SQL é um serviço de banco de dados relacional totalmente gerenciado fornecido pelo Google Cloud, com suporte para os mecanismos de banco de dados MySQL, PostgreSQL e SQL Server.
- **Artifact Registry** - Serviço dgerenciador de pacotes universal para todos os artefatos e dependências de compilação.