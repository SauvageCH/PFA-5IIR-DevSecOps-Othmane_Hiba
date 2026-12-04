
FROM nginx:1.30.8-alpine3.24

# Mise à jour des paquets du système Alpine
RUN apk upgrade --no-cache

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
