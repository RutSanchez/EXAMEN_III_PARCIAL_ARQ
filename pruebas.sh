#!/usr/bin/env bash
# Comandos de las 8 pruebas (ejecutar de a una para las capturas/video)
source .env
echo "== 1 =="; docker compose ps
echo "== 2 =="; for i in $(seq 1 6); do curl -i localhost:$PROXY_PORT; echo; done
echo "== 3 =="; docker stop $(docker compose ps -q api | head -1); for i in 1 2 3; do curl -i localhost:$PROXY_PORT; echo; done
echo "== 4 =="; docker compose stop api; curl -i localhost:$PROXY_PORT
docker compose start api
echo "== 5 =="; docker compose exec cliente ping -c 2 redis; docker compose exec cliente curl -s proxy
echo "== 6 =="; docker compose exec api id
echo "== 7 =="; docker stats --no-stream
echo "== 8 =="; docker compose config | grep -i redis_password
