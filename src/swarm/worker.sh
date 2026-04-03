#!/bin/bash
set -e

echo "=== Установка Docker на worker ==="
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

usermod -G docker vagrant

echo "=== Ожидание токена от менеджера ==="
while [ ! -f /vagrant/worker-token.txt ]; do
  echo "Токен ещё не готов... ждём 5 сек"
  sleep 5
done

TOKEN=$(cat /vagrant/worker-token.txt)
MANAGER_IP="192.168.56.10"

echo "=== Подключение к Swarm как worker ==="
docker swarm join --token $TOKEN $MANAGER_IP:2377

echo "✅ Worker подключён к Swarm."
