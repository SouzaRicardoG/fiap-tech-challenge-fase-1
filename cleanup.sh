#!/bin/bash

# --- CONFIGURAÇÃO DE VARIÁVEIS (Mesmas da criação) ---
export PROJECT_ID=$(gcloud config get project)
export PROJECT_NUMBER=$(gcloud projects describe ${PROJECT_ID} --format="value(projectNumber)")
export REGION="us-central1"
export DB_INSTANCE_NAME="tech-db-instance"
export BUCKET_NAME="${PROJECT_ID}-ml-models"
export REPO_NAME="tech-repo"
export SERVICE_NAME="api-tech-service"
export SERVICE_NAME_DASH="dashboard-tech"

echo "⚠️  ATENÇÃO: Este script irá EXCLUIR PERMANENTEMENTE os recursos do projeto: $PROJECT_ID"
echo "Recursos a serem excluídos: Cloud Run, SQL, Storage, Artifacts e Networking."
read -p "Tem certeza que deseja continuar? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelado."
    exit 1
fi

echo "-----------------------------------------------------"
echo "🗑️  1. Removendo Serviços Cloud Run..."
echo "-----------------------------------------------------"
# Exclui API
gcloud run services delete $SERVICE_NAME --region $REGION --quiet || echo "⚠️ Serviço $SERVICE_NAME não encontrado ou já excluído."
# Exclui Dashboard
gcloud run services delete $SERVICE_NAME_DASH --region $REGION --quiet || echo "⚠️ Serviço $SERVICE_NAME_DASH não encontrado ou já excluído."

echo "-----------------------------------------------------"
echo "🗑️  2. Removendo Instância Cloud SQL..."
echo "-----------------------------------------------------"
# Nota: Ao excluir a instância, os bancos e usuários dentro dela são excluídos automaticamente.
gcloud sql instances delete $DB_INSTANCE_NAME --quiet || echo "⚠️ Instância $DB_INSTANCE_NAME não encontrada ou já excluída."

echo "-----------------------------------------------------"
echo "🗑️  3. Removendo Bucket Cloud Storage..."
echo "-----------------------------------------------------"
# --recursive é necessário para apagar se tiver arquivos dentro (.pkl)
gcloud storage rm --recursive gs://$BUCKET_NAME || echo "⚠️ Bucket $BUCKET_NAME não encontrado ou já excluído."

echo "-----------------------------------------------------"
echo "🗑️  4. Removendo Repositório Artifact Registry..."
echo "-----------------------------------------------------"
# Exclui o repositório e todas as imagens dentro
gcloud artifacts repositories delete $REPO_NAME --location=$REGION --quiet || echo "⚠️ Repositório $REPO_NAME não encontrado ou já excluído."

echo "-----------------------------------------------------"
echo "🗑️  5. Limpando Networking (VPC Peering e IPs)..."
echo "-----------------------------------------------------"
# Remove a conexão de peering
gcloud services vpc-peerings delete \
    --service=servicenetworking.googleapis.com \
    --network=default --quiet || echo "⚠️ Peering não encontrado ou já removido."

# Remove a reserva de IP
gcloud compute addresses delete google-managed-services-default \
    --global --quiet || echo "⚠️ Endereço IP reservado não encontrado ou já removido."

echo "-----------------------------------------------------"
echo "🗑️  6. Removendo Bindings de IAM (Limpeza de Permissões)..."
echo "-----------------------------------------------------"
# É boa prática remover as permissões extras concedidas

# Cloud Build (Artifact Writer)
gcloud projects remove-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
    --role="roles/artifactregistry.writer" --condition=None --quiet || true

# Cloud Build (Artifact Admin - Temporário)
gcloud projects remove-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
    --role="roles/artifactregistry.admin" --condition=None --quiet || true

# Compute Engine (Artifact Writer)
gcloud projects remove-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/artifactregistry.writer" --condition=None --quiet || true

# Compute Engine (Storage Admin)
gcloud projects remove-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/storage.objectAdmin" --condition=None --quiet || true

# Compute Engine (Cloud SQL Client)
gcloud projects remove-iam-policy-binding $PROJECT_ID \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role="roles/cloudsql.client" --condition=None --quiet || true

echo "-----------------------------------------------------"
echo "✅ Limpeza Concluída!"
echo "-----------------------------------------------------"