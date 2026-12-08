#!/usr/bin/env bash
set -euo pipefail

# Uso: sudo ./setup-ec2.sh [INSTANCE_LABEL] [CAMINHO_INDEX_HTML]
# Se INSTANCE_LABEL não for informado, tenta obter o Instance ID via IMDSv2 da AWS
# e faz fallback para o hostname da máquina.

SOURCE_HTML="${2:-$(dirname "$0")/index.html}"
TARGET_HTML="/var/www/html/index.html"

if [ ! -f "$SOURCE_HTML" ]; then
  echo "Erro: arquivo '$SOURCE_HTML' não encontrado." >&2
  exit 1
fi

if [ -n "${1:-}" ]; then
  INSTANCE_LABEL="$1"
else
  IMDS_TOKEN=$(curl -sS --connect-timeout 2 -X PUT "http://169.254.169.254/latest/api/token" \
    -H "X-aws-ec2-metadata-token-ttl-seconds: 60" || true)
  if [ -n "$IMDS_TOKEN" ]; then
    INSTANCE_ID=$(curl -sS --connect-timeout 2 -H "X-aws-ec2-metadata-token: $IMDS_TOKEN" \
      "http://169.254.169.254/latest/meta-data/instance-id" || true)
  else
    INSTANCE_ID=""
  fi

  if [ -n "$INSTANCE_ID" ]; then
    INSTANCE_LABEL="ec2-pagaja ($INSTANCE_ID)"
  else
    INSTANCE_LABEL="$(hostname)"
  fi
fi

echo "Instalando e configurando Nginx..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx

echo "Publicando index.html com INSTANCE_LABEL='$INSTANCE_LABEL'..."
cp "$SOURCE_HTML" "$TARGET_HTML"

# Substitui a constante INSTANCE_LABEL no script e o texto padrão do badge #host no rodapé
sed -i -E "s|const INSTANCE_LABEL = \"[^\"]*\";|const INSTANCE_LABEL = \"${INSTANCE_LABEL}\";|" "$TARGET_HTML"
sed -i -E "s|<span class=\"badge\" id=\"host\">[^<]*</span>|<span class=\"badge\" id=\"host\">${INSTANCE_LABEL}</span>|" "$TARGET_HTML"

systemctl enable nginx
systemctl restart nginx

echo "Concluído! Página publicada na porta 80 com rótulo: $INSTANCE_LABEL"
