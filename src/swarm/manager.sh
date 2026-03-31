#!/bin/bash
set -e

echo "=== Установка Docker на manager01 ==="
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

usermod -aG docker vagrant

echo "=== Инициализация Docker Swarm ==="
# Инициализируем Swarm с advertise-адресом по приватному IP
docker swarm init --advertise-addr 192.168.56.10

echo "=== Токен для воркеров (сохранён в /vagrant/worker-token.txt) ==="
docker swarm join-token worker -q > /vagrant/worker-token.txt

echo "✅ Manager готов. Токен сохранён."