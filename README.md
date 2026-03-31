# 📊 DO9_Monitoring - Расширенный мониторинг микросервисного приложения

**Проект по настройке полноценного стека мониторинга (Prometheus, Loki, Grafana, Alertmanager) для микросервисного приложения бронирования отелей, развернутого в Docker Swarm**

[![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?logo=prometheus&logoColor=white)](https://prometheus.io/)
[![Grafana](https://img.shields.io/badge/Grafana-F46800?logo=grafana&logoColor=white)](https://grafana.com/)
[![Loki](https://img.shields.io/badge/Loki-00BFFF?logo=loki&logoColor=white)](https://grafana.com/oss/loki/)
[![Alertmanager](https://img.shields.io/badge/Alertmanager-FF6C37?logo=prometheus&logoColor=white)](https://prometheus.io/docs/alerting/latest/alertmanager/)
[![Docker Swarm](https://img.shields.io/badge/Docker_Swarm-2496ED?logo=docker&logoColor=white)](https://docs.docker.com/engine/swarm/)
[![Java](https://img.shields.io/badge/Java-ED8B00?logo=java&logoColor=white)](https://www.java.com/)

## 📋 О проекте

Проект по настройке системы мониторинга (observability) для микросервисного приложения бронирования отелей. Включает:

- Сбор метрик приложения с помощью Micrometer и Prometheus
- Централизованный сбор логов через Loki + Promtail
- Визуализацию метрик и логов в Grafana
- Настройку алертинга и отправку уведомлений в Telegram и email через Alertmanager

Проект базируется на Docker Swarm кластере, созданном в проекте **D07_Docker_Compose**, и расширяет его функциональность.

## 📚 Документация

- [**Описание задания**](docs/README_RUS.md) - детальное описание задач проекта
- [**Отчёт о выполнении**](src/report.md) - подробный отчёт с описанием всех этапов и скриншотами

## 🏗️ Структура проекта
```
DO9_Monitoring/
├── README.md
├── docs/
│ └── README_RUS.md
├── src/
│ ├── report.md # Отчёт о выполнении
│ ├── screen/ # Скриншоты выполнения
│ ├── monitoring/ # Конфигурации мониторинга
│ │ ├── prometheus.yml # Конфигурация Prometheus
│ │ ├── loki-config.yml # Конфигурация Loki
│ │ ├── promtail-config.yml # Конфигурация Promtail
│ │ ├── alertmanager.yml # Конфигурация Alertmanager
│ │ ├── alerts.yml # Правила алертинга
│ │ ├── blackbox.yml # Конфигурация blackbox-exporter
│ │ └── docker-compose.monitoring.yml # Стек мониторинга
│ ├── swarm/ # Скрипты для Swarm
│ │ ├── manager.sh
│ │ └── worker.sh
│ ├── services/ # Dockerfile для микросервисов
│ │ ├── booking-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── gateway-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── hotel-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── loyalty-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── payment-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── report-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ ├── session-service/
│ │ │ ├── Dockerfile
│ │ │ └── wait-for-it.sh
│ │ └── database/
│ │ └── init.sql
│ ├── Vagrantfile
│ ├── docker-compose.swarm.yml
│ ├── application_tests.postman_collection.json
│ ├── monitoring_env.json
│ └── Monitoring DashboardV3.json # Готовый дашборд Grafana
```
## 🛠️ Выполненные задачи

### ✅ **Part 1. Получение метрик и логов**
- **Добавление метрик в микросервисы** с помощью библиотеки Micrometer:
  - Количество отправленных сообщений в RabbitMQ (booking-service)
  - Количество обработанных сообщений (report-service)
  - Количество бронирований (booking-service)
  - Количество запросов на gateway (gateway-service)
  - Количество запросов на авторизацию (session-service)
- **Сбор логов** через Loki + Promtail, настройка relabel-правил для обогащения меток
- **Развёртывание стека мониторинга**:
  - Prometheus (сбор метрик)
  - Loki (хранение логов)
  - Promtail (агент сбора логов с каждой ноды)
  - Node Exporter (метрики узлов)
  - cAdvisor (метрики контейнеров)
  - Blackbox Exporter (проверка доступности внешних ресурсов)
  - Grafana (визуализация)

### ✅ **Part 2. Визуализация**
- **Настройка Grafana**: добавление источников данных Prometheus и Loki
- **Создание дашборда** с 15+ панелями, включая:
  - Количество нод, контейнеров, стеков
  - Использование CPU и RAM по сервисам и узлам
  - Метрики приложения (количество бронирований, запросов на gateway и т.д.)
  - Логи приложения
  - Доступность google.com через Blackbox

### ✅ **Part 3. Отслеживание критических событий**
- **Развёртывание Alertmanager** в стеке мониторинга
- **Создание правил алертинга**:
  - Доступная память меньше 100 МБ
  - Использование RAM контейнером больше 1 ГБ
  - Использование CPU контейнером больше 10%
- **Настройка уведомлений**:
  - Email (через Gmail с паролем приложения)
  - Telegram (через бота)

## 💡 Приобретённые навыки

### 📈 **Мониторинг и Observability**
- Инструментация Java-приложений метриками (Micrometer)
- Настройка экспортеров (node_exporter, cAdvisor, blackbox_exporter)
- Сбор метрик в Prometheus и написание PromQL-запросов
- Централизованный сбор логов с Loki + Promtail
- Визуализация данных в Grafana (дашборды, панели)
- Настройка алертинга и отправка уведомлений

### 🐳 **Docker Swarm**
- Развёртывание стека мониторинга в Swarm
- Использование оверлейных сетей для взаимодействия сервисов
- Обновление стека приложения с новыми версиями образов

### 🧪 **Тестирование**
- Запуск Postman-тестов через Newman для генерации нагрузки
- Проверка срабатывания алертов и получения уведомлений

## 🚀 Как использовать этот проект

### Предварительные требования
- Установленные Docker, Vagrant, VirtualBox
- Аккаунт на Docker Hub (для образов)
- Настроенный SMTP (Gmail) и Telegram-бот

### Запуск инфраструктуры
```bash
# Клонируем репозиторий
git clone https://github.com/Swarthma/DO9_Monitoring.git
cd DO9_Monitoring/src

# Запускаем виртуальные машины
vagrant up

# Заходим на manager
vagrant ssh manager01

#Создаем внешнюю оверлейная сеть
docker network create --driver overlay --attachable app-network

docker network create --driver overlay --attachable monitoring-network

# Развёртываем стек приложения (с метриками)
docker stack deploy -c docker-compose.swarm.yml app

# Генерируем нагрузку
newman run application_tests.postman_collection.json -e monitoring_env.json

# Развёртываем стек мониторинга
docker stack deploy -c monitoring/docker-compose.monitoring.yml monitoring

# Проверяем доступность сервисов
# Prometheus: http://192.168.56.10:9090
# Grafana: http://192.168.56.10:3000 (admin/admin)
# Alertmanager: http://192.168.56.10:9093
```

## 📊 Результаты проекта

- **Полноценная система observability** для микросервисного приложения
- **Сбор 5+ кастомных метрик** из Java-приложений
- **Централизованные логи** с возможностью фильтрации по сервисам
- **Визуализация всех ключевых показателей** в едином дашборде
- **Алертинг** с уведомлениями в Telegram и email

## 🔗 Связанные проекты

- [**D07 – Docker Compose & Swarm**](https://github.com/Swarthma/D07_Docker_Compose) – основа инфраструктуры
- [**D08 – Ansible & Consul**](https://github.com/Swarthma/D08_AutomationTools) – автоматизация
- [**D06 – CI/CD с GitLab**](https://github.com/Swarthma/D06_CICD) – непрерывная интеграция
- [**D01–D05**](https://github.com/Swarthma) – основы Linux, сети, Docker

---

**Проект выполнен в образовательных целях для освоения систем мониторинга и observability в микросервисной архитектуре.**

## 👨‍💻 Автор

**Галиуллин Линар** – начинающий DevOps инженер

[![Email](https://img.shields.io/badge/Email-linar.9207@gmail.com-D14836?logo=gmail)](mailto:linar.9207@gmail.com)
[![Telegram](https://img.shields.io/badge/Telegram-@Linar9207-2CA5E0?logo=telegram&logoColor=white)](https://t.me/Linar9207)
[![GitHub](https://img.shields.io/badge/GitHub-Swarthma-181717?logo=github)](https://github.com/Swarthma)

---

**Технологии:** Prometheus, Loki, Grafana, Alertmanager, Docker Swarm, Micrometer, Java, Postman, Vagrant
