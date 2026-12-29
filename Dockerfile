FROM nginx:alpine

RUN apk update && apk upgrade --no-cache && \
    echo "<h1>Dev-Ops-18 Trusted SLO-Gated Delivery</h1>" > /usr/share/nginx/html/index.html

EXPOSE 80
