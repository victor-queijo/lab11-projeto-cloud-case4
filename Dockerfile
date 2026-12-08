FROM nginx:alpine

# Metadados do projeto
LABEL project="LAB11 - Projeto Cloud (Devops-LAB) - Case 4 (PagaJa)"

# Rótulo padrão da instância (sobrescrito em runtime via -e INSTANCE_LABEL=...)
ENV INSTANCE_LABEL="ec2-pagaja-docker"

# Copia a one-page original do Case 4 (sem alterar o arquivo do repositório)
COPY 11.1_ProjetoCloud_TurmaA/onepages/case4_pagaja/index.html /usr/share/nginx/html/index.html

# Script de inicialização do Nginx para injetar INSTANCE_LABEL no rodapé em runtime
RUN printf '%s\n' \
  '#!/bin/sh' \
  'set -eu' \
  'LABEL="${INSTANCE_LABEL:-$(hostname)}"' \
  'TARGET="/usr/share/nginx/html/index.html"' \
  'sed -i -E "s|const INSTANCE_LABEL = \"[^\"]*\";|const INSTANCE_LABEL = \"${LABEL}\";|" "$TARGET"' \
  'sed -i -E "s|<span class=\"badge\" id=\"host\">[^<]*</span>|<span class=\"badge\" id=\"host\">${LABEL}</span>|" "$TARGET"' \
  'echo "PagaJa configurado com INSTANCE_LABEL=${LABEL}"' \
  > /docker-entrypoint.d/10-inject-instance-label.sh \
  && chmod +x /docker-entrypoint.d/10-inject-instance-label.sh

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
