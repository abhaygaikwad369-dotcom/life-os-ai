# Build from repo root: docker build -f web_deploy/Dockerfile -t lifeos-web .
FROM nginx:1.27-alpine
COPY web_deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY app/build/web /usr/share/nginx/html
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
