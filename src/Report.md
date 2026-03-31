# Мониторинг

## Contents

1. [Chapter I](#chapter-i) 
2. [Chapter II](#chapter-ii) \
   2.1. [Получение метрик и логов](#part-1-получение-метрик-и-логов) \
   2.2. [Визуализация](#part-2-визуализация) \
   2.3. [Отслеживание критических событий](#part-3-отслеживание-критических-событий) 


## Chapter I

Мониторинг приложения — важная часть разработки любого ПО. Мониторинг обычно включает в себя сбор и визуализацию метрик и логов как приложения, так и инфраструктуры, в которой это приложение развернуто.

**Метрики** — это числовые значения, отображающие актуальные параметры и эффективность работы приложения. **Логи** — это текстовые записи с важной информацией о ходе работы приложения.

Фактически, связка Prometheus и Grafana является одним из наиболее часто используемых решений задач сбора и визуализации метрик в приложениях и распределенных системах. Loki — это вдохновленный Prometheus инструмент сбора текстовых логов.

## Chapter II

Итогом выполненной работы должен быть отчет с подробными описаниями выполнения каждого из пунктов, подкрепленного скриншотами. Отчет формируется в виде markdown файла в директории `src` с именем `REPORT.MD`.

## Part 1. Получение метрик и логов

В этой главе тебе предстоит настроить Prometheus и Loki для сбора метрик и логов приложения.



### Задание

1. Используем Docker Swarm из проекта DO7_Docker_Compose как шаблон, так как после добавления требующихся метрик нам понадобиться обновить используемые Docker-образы. для удобства так же используем ранее используемый Vagrantfile и скрипты для иницилизации SWARM.

2. Написать при помощи библиотеки Micrometer сборщики следующих метрик приложения: 
   - количество отправленных сообщений в rabbitmq;
   - количество обработанных сообщений в rabbitmq;
   - количество бронирований;
   - количество полученных запросов на gateway;
   - количество полученных запросов на авторизацию пользователей.

## Доработке сервиса `booking-service` для сбора метрик
- в сервис booking-service были добавлены две метрики:
rabbitmq.sent.messages – количество сообщений, отправленных в RabbitMQ;

bookings.total – количество успешно созданных бронирований.

Для этого были модифицированы следующие файлы:

### 1. pom.xml – добавлены зависимости Spring Boot Actuator и Micrometer Prometheus.

2. application.properties – включены эндпоинты Actuator и настройки экспорта метрик.

3. QueueProducer.java – внедрён счётчик отправленных сообщений.

4. BookingServiceImplementation.java – внедрён счётчик бронирований.

Ниже подробно описаны все изменения.

1. Модификация pom.xml
До изменений в файле отсутствовали зависимости для мониторинга.
После добавлены две зависимости в секцию <dependencies>:

```
<!-- Spring Boot Actuator for monitoring -->
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>

<!-- Micrometer Prometheus registry -->
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```
Назначение:

`spring-boot-starter-actuator` предоставляет эндпоинты для мониторинга (/health, /info, /metrics, /prometheus), через которые метрики будут экспортироваться.

`micrometer-registry-prometheus` добавляет поддержку формата Prometheus для метрик Micrometer. Без этой зависимости метрики не будут доступны в нужном формате.

### 2. Модификация application.properties
В конец файла добавлены следующие строки:
```
# Actuator configuration
management.endpoints.web.exposure.include=health,info,metrics,prometheus
management.endpoint.health.show-details=always

# Micrometer configuration
management.metrics.export.prometheus.enabled=true
management.metrics.distribution.percentiles-histogram.http.server.requests=true

# Add common tags for Prometheus
management.metrics.tags.application=booking-service
management.metrics.tags.environment=production
```
Назначение:

`management.endpoints.web.exposure.include` – открывает доступ к эндпоинтам Actuator, в том числе /actuator/prometheus, где будут публиковаться метрики.

`management.metrics.export.prometheus.enabled=true` – включает экспорт метрик в формате Prometheus.

`management.metrics.tags.application=booking-service` – добавляет общий тег `application="booking-service"` ко всем метрикам сервиса. Это позволяет идентифицировать источник в Prometheus при сборе данных с нескольких сервисов.
### 3. Модификация QueueProducer.java
В класс `QueueProducer`, отвечающий за отправку статистических сообщений в`RabbitMQ`, добавлен счётчик отправленных сообщений.

До изменений метод `putStatistics` только отправлял сообщение.
После внесены следующие изменения:

Добавлены импорты Micrometer: Counter, MeterRegistry, PostConstruct.
```
// 
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import javax.annotation.PostConstruct;
```



Внедрён MeterRegistry через @Autowired.

```
// 
    @Autowired
    private MeterRegistry meterRegistry;
```

Объявлен счётчик sentMessagesCounter.
``` 
private Counter sentMessagesCounter;
```

В методе, помеченном @PostConstruct, счётчик инициализируется с именем rabbitmq.sent.messages, описанием и тегом service=booking-service.
```
@PostConstruct
    public void init() {
        sentMessagesCounter = Counter.builder("rabbitmq.sent.messages")
                .description("Total number of messages sent to RabbitMQ")
                .tag("service", "booking-service")
                .register(meterRegistry);
    }

```

В методе putStatistics после успешной отправки вызывается sentMessagesCounter.increment().
```
public void putStatistics(BookingStatisticsMessage bookingStatisticsMessage) throws JsonProcessingException {
        System.out.println("Sending message...");
        rabbitTemplate.setExchange(fanoutExchange);
        rabbitTemplate.convertAndSend(objectMapper.writeValueAsString(bookingStatisticsMessage));
        System.out.println("Message was sent successfully!");

        sentMessagesCounter.increment();
    }
```
### 4. Модификация BookingServiceImplementation.java

В класс BookingServiceImplementation, реализующий логику бронирования, добавлен счётчик успешных бронирований.

Изменения:

- Добавлены импорты `Counter, MeterRegistry, PostConstruct`.
```
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import javax.annotation.PostConstruct;
```

- Внедрён `MeterRegistry` и объявлен счётчик `bookingsCounter`.
```
  private MeterRegistry meterRegistry;

    private Counter bookingsCounter;
```
- В методе `@PostConstruct initMetrics()` счётчик инициализируется с именем `bookings.total`и тегом `service=booking-service`.
```
@PostConstruct
    public void initMetrics() {
        bookingsCounter = Counter.builder("bookings.total")
                .description("Total number of bookings created")
                .tag("service", "booking-service")
                .register(meterRegistry);
                }

```


- В методе bookHotel, после успешного сохранения брони в базу данных `(reservationRepository.save(reservation))`, добавлен вызов `bookingsCounter.increment()`.
```
  reservationRepository.save(reservation);
               
                bookingsCounter.increment();
```

Счётчик увеличивается только при успешном сохранении брони в базу данных. Это гарантирует, что учитываются только реально созданные бронирования.

### Доработка сервиса report-service для сбора метрики "количество обработанных сообщений в RabbitMQ"

Добавляем во все сервисы `pom.xml и application.properties` зависимоcти 

в `pom.xml`
```
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
```
и 
в `application.properties`

```
# Actuator configuration
management.endpoints.web.exposure.include=health,info,metrics,prometheus
management.endpoint.health.show-details=always

# Micrometer configuration
management.metrics.export.prometheus.enabled=true
management.metrics.distribution.percentiles-histogram.http.server.requests=true

# Add common tags for Prometheus
management.metrics.tags.application=report-service
management.metrics.tags.environment=production
```
Модификация `QueueConsumer.java`

- Импорты Micrometer: Counter, MeterRegistry, PostConstruct.
```
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import javax.annotation.PostConstruct;

```

Внедрение MeterRegistry.
```
@Autowired
    private MeterRegistry meterRegistry;

```


Объявление счётчика processedMessagesCounter.

```
private Counter processedMessagesCounter;
```

Инициализацию счётчика в методе @PostConstruct.
```
@PostConstruct
    public void init() {
        processedMessagesCounter = Counter.builder("rabbitmq.processed.messages")
                .description("Total number of messages processed from RabbitMQ")
                .tag("service", "report-service")
                .register(meterRegistry);
```

Увеличение счётчика при успешной обработке сообщения (в методе processMessage).
```
processedMessagesCounter.increment();
```
## Доработка сервиса gateway-service для сбора метрики "количество полученных запросов"
###  Модификация GatewayController.java

Файл: `/services/gateway-service/src/main/java/com/s21/devops/sample/gatewayservice/Controller/GatewayController.java`
 В каждый публичный метод контроллера (кроме, возможно, обработчиков исключений) добавляем увеличение счётчика запросов. Для этого:
 - Добавляем импорты Micrometer.
 ```
 import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import javax.annotation.PostConstruct;
 ```

Внедряем MeterRegistry.
```
private MeterRegistry meterRegistry;
```

Объявляем счётчик gatewayRequestsCounter.
```
private Counter gatewayRequestsCounter;
```

Инициализируем его в методе @PostConstruct.

```
@PostConstruct
    public void init() {
        gatewayRequestsCounter = Counter.builder("gateway.requests.total")
                .description("Total number of requests to gateway")
                .tag("service", "gateway-service")
                .register(meterRegistry);
    }
```


Аналогичные действия были выполнены для остальных сервисов. После публикации образов стек приложения был обновлен командой:

В начале каждого метода контроллера (или перед выполнением логики) вызываем gatewayRequestsCounter.increment()

Например 
```
  @PostMapping("/users")
    public void createUser(@Valid @RequestBody CreateUserReq createUserReq, @RequestHeader("Authorization") String authorization)
            throws UserAlreadyExistsException {
      gatewayRequestsCounter.increment();   // <-- счётчик
        sessionService.createUser(createUserReq, authorization);
```
## Доработка сервиса session-service для сбора метрики "количество полученных запросов на авторизацию"
### Модификация SessionController.java

Добавлены импорты Micrometer: Counter, MeterRegistry, PostConstruct.

```
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import javax.annotation.PostConstruct;
```

Внедрён MeterRegistry и объявлен счётчик authRequestsCounter.

```
@Autowired
    private MeterRegistry meterRegistry;

    private Counter authRequestsCounter;
    
```

Инициализация счётчика в методе @PostConstruct.

```
 @PostConstruct
    public void init() {
        authRequestsCounter = Counter.builder("auth.requests.total")
                .description("Total number of authentication requests (login, register, validate, refresh)")
                .tag("service", "session-service")
                .register(meterRegistry);
    }
```

В каждый метод, отвечающий за авторизацию (authorize, validateToken, refresh, createUser), добавлен вызов authRequestsCounter.increment().

Например 
 ```
  @GetMapping("/authorize")
    public ResponseEntity<Void> authorize(@RequestHeader("authorization") String authorization)
            throws InvalidKeySpecException, NoSuchAlgorithmException, EntityNotFoundException, RoleNotFoundException {
        authRequestsCounter.increment();   // <--счётчик
        String jwtToken = sessionService.authorize(authorization);
        return ResponseEntity.ok().header("Authorization", "Bearer " + jwtToken).header("Access-Control-Expose-Headers", "authorization").build();
    }
```




После внесения всех необходимых изменений в исходный код микросервисов (добавление зависимостей, настроек и кода метрик) потребовалось пересобрать `Docker-образы` для каждого сервиса и загрузить их в `Docker Hub`. Это необходимо для того, чтобы обновленные версии приложений могли быть развернуты в кластере `Docker Swarm`.

Для каждого сервиса (`booking-service, gateway-service, hotel-service, loyalty-service, payment-service, report-service, session-service`) были выполнены следующие шаги:

- Сборка Docker-образа с новым тегом (например, 3.0):


```
docker build -t swarthma/<имя_сервиса>:3.0 .
```
Публикация образа в Docker Hub (предварительно выполнен docker login)

```
docker push swarthma/<имя_сервиса>:3.0
```

В результате все образы с метриками стали доступны в репозитории swarthma на Docker Hub. Это позволило в дальнейшем использовать их в файле docker-compose.swarm.yml при обновлении стека приложения.

Пример для `booking-service`:

```
cd /vagrant/src/services/booking-service
docker build -t swarthma/booking-service:3.0 .
docker push swarthma/booking-service:3.0
```



3. Добавить логи приложения с помощью Loki.

Для централизованного сбора и хранения логов всех микросервисов и компонентов инфраструктуры был развернут стек `Loki + Promtail`. `Loki` выступает в роли хранилища и обработчика логов, а `Promtail` — агент, который собирает логи с каждой ноды `Docker Swarm` и отправляет их в `Loki`.
Файл `loki-config.yml` содержит настройки сервера Loki, правила хранения и схему индексации. Ниже приведен файл с подробными комментариями к каждой строке.

![Конфигурация Loki](screen/Part1.%20loki-config.png)
 
 `Promtail` запускается на каждой ноде кластера (режим global) и собирает логи со всех контейнеров. Конфигурация `promtail-config.yml`:

![Конфигурация Promtail](screen/Part1.Promtail-config.png)
Благодаря этим relabel-правилам каждый лог-запись обогащается метками `container, swarm_service, node`, что позволяет в `Grafana` удобно фильтровать логи по конкретному сервису (например, `{swarm_service="app_booking-service"}`).

4. Создать новый стек для Docker Swarm из сервисов с Prometheus Server, Loki, node_exporter, blackbox_exporter, cAdvisor. Проверить получение метрик на порту 9090 через браузер.

Для развертывания всех компонентов мониторинга был подготовлен файл docker-compose.monitoring.yml, который описывает сервисы Prometheus, Loki, экспортёров и Grafana.
![docker-compose.monitoring](screen/Part1.docker-compose.monitoring1.png
)
![docker-compose.monitoring](screen/Part1.docker-compose.monitoring2.png)
![docker-compose.monitoring](screen/Part1.docker-compose.monitoring3.png)
![docker-compose.monitoring](screen/Part1.docker-compose.monitoring4.png)

### Развертывание инфраструктуры и запуск стека мониторинга
После завершения всех подготовительных работ (модификация исходного кода микросервисов, сборка и публикация образов на Docker Hub, подготовка конфигурационных файлов для мониторинга) был произведен запуск виртуальных машин с помощью Vagrant, развертывание стека приложения, генерация тестовой нагрузки и запуск стека мониторинга.

На хостовой машине была выполнена команда: `vagrant up `
После успешного запуска всех трех виртуальных машин (manager01, worker01, worker2) и выполнения скриптов инициализации Swarm, был выполнен вход на manager01: `vagrant ssh manager01`
Все подготовленные файлы (исходные коды микросервисов, конфигурационные файлы мониторинга, docker-compose файлы и тесты Postman) были размещены в директории /home/vagrant.

Перед развертыванием стеков была создана внешняя оверлейная сеть app-network monitoring-network, которая будет использоваться для взаимодействия сервисов b мониторинга между собой:

`docker network create --driver overlay --attachable app-network`

`docker network create --driver overlay --attachable monitoring-network`

Первым делом был развернут стек микросервисов приложения. Для этого использовался файл `docker-compose.swarm.yml`

```
docker stack deploy -c docker-compose.swarm.yml app
```

После запуска была проверена готовность всех сервисов:
![docker stack deploy -c docker-compose.swarm.yml app - docker service ls](screen/Part1.docker%20stack%20deploy%20-c%20docker-compose.swarm.yml%20app.png)
Вывод команды показал, что все 9 сервисов (7 микросервисов + postgres + rabbitmq) запущены и имеют необходимое количество реплик (2 для каждого микросервиса, 1 для БД и RabbitMQ).

### Генерация тестовой нагрузки с помощью Newman

Для наполнения метрик реальными значениями и проверки работоспособности приложения был запущен Newman – инструмент командной строки для запуска коллекций Postman. Коллекция тестов application_tests.postman_collection.json и файл окружения monitoring_env.json 
`newman run application_tests.postman_collection.json -e /vagrant/monitoring_env.json`
![Генерация тестовой нагрузки](screen/Part1.Генерация%20тестовой%20нагрузки.png)

Тесты успешно прошли, что подтвердило корректную работу всех эндпоинтов приложения. В результате выполнения тестов были созданы несколько бронирований, отправлены сообщения в RabbitMQ, выполнены запросы к gateway и авторизация. Это привело к увеличению значений всех добавленных счётчиков метрик.

Развертывание стека мониторинга
Все конфигурационные файлы для мониторинга (docker-compose.monitoring.yml, prometheus.yml, alerts.yml, loki-config.yml, promtail-config.yml, blackbox.yml, alertmanager.yml) были заранее подготовлены и помещены в директорию /monitoring. Запуск стека выполнен командой:
```
docker stack deploy -c docker-compose.monitoring.yml monitoring
```
После запуска проверено состояние сервисов: `docker service ls | grep monitoring`
![docker service ls | grep monitoring](screen/Part1.%20docker%20service%20ls%20|%20grep%20monitoring.png)
Все 8 сервисов (prometheus, node-exporter, cadvisor, blackbox-exporter, loki, grafana, promtail, alertmanager) перешли в состояние replicated или global с ожидаемым количеством реплик.

### Проверка сбора метрик и логов

Для проверки корректности сбора метрик был открыт веб-интерфейс Prometheus по адресу http://192.168.56.10:9090/targets. Все цели, включая spring-boot-apps (микросервисы), node-exporter, cadvisor, blackbox, находились в состоянии UP.
![http://192.168.56.10:9090/targets](screen/Part1.%20Prometheus1.png)
![http://192.168.56.10:9090/targets](screen/Part1.Prometheus2.png)

## Part 2. Визуализация

В этой главе тебе предстоит настроить Grafana для визуализации метрик и логов.

### Задание

1. Развернуть grafana как новый сервис в стеке мониторинга.
Grafana была добавлена в стек мониторинга как отдельный сервис. В файле `docker-compose.monitoring.yml` присутствует секция:

![Развёртывание Grafana](screen/Part2.Развёртывание%20Grafana.png)

После деплоя стека мониторинга Grafana стала доступна по адресу `http://192.168.56.10:3000`. Для входа использованы учётные данные: логин admin, пароль admin (по умолчанию). Сразу после первого входа были добавлены два источника данных:

`Prometheus – URL http://prometheus:9090 `(тип Prometheus, доступ по имени сервиса в сети Docker Swarm).

`Loki – URL http://loki:3100` (тип Loki).

Оба источника успешно прошли проверку соединения (Save & Test).
![источник данных](screen/Part2.Источник%20данных.png)


2. Добавить в Grafana дашборд со следующими метриками:

Был создан новый дашборд с именем `Monitoring Dashboard`, в который последовательно добавлены все требуемые метрики. Для каждой метрики подобраны соответствующие `PromQL-запросы`, тип визуализации и настройки легенды. Ниже представлено подробное описание каждой панели.

   - количество нод;
![количество нод](screen/Part2.количество%20нод.png)
Запрос (PromQL):
```
promql
count(count(node_cpu_seconds_total) by (instance))
```
Пояснение: Внутренний подзапрос группирует метрику node_cpu_seconds_total по уникальным instance (IP:порт каждой ноды), внешний count возвращает количество таких групп, то есть число узлов в кластере.
Тип панели: Stat.
Настройки: Единицы измерения – none.


  - количество контейнеров;

![Количество контейнеров](screen/Part2.Количество%20контейнеров.png)
```
promql
count(container_last_seen)
```
Пояснение: Метрика `container_last_seen` от `cAdvisor` обновляется для каждого активного контейнера. Подсчёт количества таких временных рядов даёт общее число контейнеров в кластере (включая системные и контейнеры мониторинга).
Тип панели: Stat.
Настройки: Единицы – none.

   - количество стеков;
![Количество стеков](screen/Part2.Количество%20стеков.png)
```
promql
count(count(container_last_seen{container_label_com_docker_stack_namespace!=""}) by (container_label_com_docker_stack_namespace))
```
Пояснение: Фильтруем контейнеры, у которых есть метка стека ( app, monitoring). Группируем по значению этой метки и считаем количество групп. Результат – число развёрнутых стеков.
Тип панели: Stat.

   - использование CPU по сервисам;

По заданию требуется отобразить загрузку CPU для каждого сервиса. В дашборде созданы две отдельные панели: для стека приложения (app) и для стека мониторинга (monitoring).

Панель «Использование CPU по сервисам (app)»
![Использование CPU по сервисам (app)](screen/Part2.использование%20CPU%20по%20сервисам.png)

```
promql
sum(rate(container_cpu_usage_seconds_total{container_label_com_docker_stack_namespace="app"}[1m])) by (container_label_com_docker_swarm_service_name)
```
Пояснение: rate(container_cpu_usage_seconds_total[1m]) вычисляет среднюю скорость потребления CPU за минуту для каждого контейнера. Затем суммируем по имени сервиса (учитывая все реплики). Результат – загрузка в долях ядра.
Тип панели: Time series.
Единицы: cores.

Панель «Использование CPU по сервисам (monitoring)»
![Использование CPU по сервисам (monitoring)](screen/Part2.Использование%20CPU%20по%20сервисам%20(monitoring).png)

```
promql
sum(rate(container_cpu_usage_seconds_total{container_label_com_docker_stack_namespace="monitoring"}[1m])) by (container_label_com_docker_swarm_service_name)
```
Тип: Time series, единицы cores.


   - использование CPU по ядрам и узлам;
Эта метрика разделена на две панели.
![Загрузка CPU по узлам (суммарная)](screen/Part2.Загрузка%20CPU%20по%20узлам%20(суммарная).png)
```
sum(rate(node_cpu_seconds_total{mode!="idle"}[1m])) by (instance)
```
Пояснение: `node_cpu_seconds_total` считает время, проведённое ядрами в разных режимах. Исключаем режим idle, оставляя только активные режимы. rate даёт среднюю загрузку за минуту, sum by (instance) суммирует по всем ядрам каждого узла.
Тип: Time series.
Единицы: cores.
Трансформации: Для отображения понятных имён узлов применены трансформации Rename by regex:
Match 10\.0\.2\.x:9100 → Replace manager01
Match 10\.0\.2\.x:9100 → Replace worker01
Match 10\.0\.2\.x:9100 → Replace worker2
Легенда: после трансформации отображаются имена узлов.

Панель «Загрузка CPU по ядрам»

![Панель «Загрузка CPU по ядрам»](screen/Part2.Загрузка%20CPU%20по%20ядрам.png)
```
promql
avg by (instance, cpu) (rate(node_cpu_seconds_total{mode!="idle"}[1m]))
```
Пояснение: Аналогично, но группировка по instance и cpu, чтобы видеть загрузку каждого ядра отдельно.
Тип: Time series.
Единицы: cores.
Легенда: настроена как {{instance}} - cpu{{cpu}} с последующей трансформацией для замены IP на имена узлов.


   - затраченная RAM;
![Затраченная RAM (память, используемая контейнерами приложения)](screen/Part2.Затраченная%20RAM%20память,%20используемая%20контейнерами%20приложения.png)

```
promql
sum(container_memory_working_set_bytes{container_label_com_docker_stack_namespace="app"}) by (container_label_com_docker_swarm_service_name)
```
Пояснение: `container_memory_working_set_bytes` показывает объём памяти, который занят контейнером (включая файловый кэш). Суммируем по имени сервиса.
Тип: Time series.
Единицы: bytes (автоматически отображаются в MB/GB).
Легенда: отображает имена сервисов.

   - доступная и занятая память;
![Доступная и занятая память на узлах](screen/Part2.Доступная%20и%20занятая%20память%20на%20узлах.png)

Три панели для каждого типа данных:

Общая память: `node_memory_MemTotal_bytes`

Свободная память: `node_memory_MemFree_bytes`

Занятая память: `node_memory_MemTotal_bytes - node_memory_MemFree_bytes`

Все три запроса добавлены в одну панель. Для каждого ряда настроена легенда: {{instance}} - Total, {{instance}} - Free, {{instance}} - Used. Применены те же трансформации для замены IP на имена узлов.
Тип панели: Time series.
Единицы: bytes.

   - количество CPU;

   ![Количество CPU](screen/Part2.Количество%20CPU.png)
   ```
   promql
count(count(node_cpu_seconds_total) by (instance, cpu)) by (instance)
```
Пояснение: Группируем по instance и cpu, затем считаем количество уникальных cpu для каждого узла – это и есть число ядер.
Тип панели: Gauge (использован тип gauge, так как нужно показать несколько значений).

   - доступность google.com;

![Доступность google.com](screen/Part2.Доступность%20google.com.png)
```
promql
probe_success{instance="https://google.com"}
```
Пояснение: Метрика от blackbox-exporter, равна 1, если google.com доступен, и 0 в противном случае.
Тип панели: Stat.
Настройки: Установлены пороги (thresholds): красный при 0, зелёный при 1. Единицы – none.

   - количество отправленных сообщений в rabbitmq;
![Количество отправленных сообщений в RabbitMQ](screen/Part2.Количество%20отправленных%20сообщений%20в%20RabbitMQ.png)
```
promql
rabbitmq_sent_messages_total{service="booking-service"}
```
Пояснение: Счётчик сообщений, отправленных booking-service в RabbitMQ.
Тип панели: Stat.
Единицы: none.

   - количество обработанных сообщений в rabbitmq;
![Количество обработанных сообщений в RabbitMQ](screen/Part2.Количество%20обработанных%20сообщений%20в%20RabbitMQ.png)
```
promql
sum(rabbitmq_processed_messages_total{service="report-service"})
```
Пояснение: Счётчик сообщений, обработанных report-service.

   - количество бронирований;
![Количество бронирований](screen/Part2.Количество%20бронирований.png)

```
promql
bookings_total{service="booking-service"}
```
Пояснение: Счётчик успешных бронирований из booking-service.
Тип: Stat.

   - количество полученных запросов на gateway;
   ![Количество полученных запросов на gateway](screen/Part2.Количество%20полученных%20запросов%20на%20gateway.png)
```
promql
gateway_requests_total{service="gateway-service"}
```
Пояснение: Общее количество запросов, принятых gateway-service.
Тип: stat

   - количество полученных запросов на авторизацию пользователей;
![Количество полученных запросов на авторизацию пользователей](screen/Part2.Количество%20полученных%20запросов%20на%20авторизацию%20пользователей.png)
```
promql
auth_requests_total{service="session-service"}
```
Пояснение: Сумма запросов к эндпоинтам session-service, связанным с аутентификацией (логин, регистрация, валидация).
Тип: stat.

   - логи приложения.
![логи приложения](screen/Part2.%20Логи%20приложения.png)

Источник данных: Loki.

```
Запрос (LogQL):

text
{swarm_service=~"app_.*"}
```
Пояснение: Выбираются логи всех контейнеров, у которых метка swarm_service начинается с app_. Эта метка была добавлена Promtail благодаря relabel-правилам.
Тип панели: Logs.
Настройки: Отображается несколько последних записей с временными метками и содержимым.

### Итоговый дашборд
После добавления всех панелей дашборд был сохранён. На скриншоте ниже представлен его общий вид .
![Итоговый дашборд](screen/Part2.дашбор1.png)
![Итоговый дашборд](screen/Part2.дашборд2.png)


## Part 3. Отслеживание критических событий

В этой главе тебе предстоит настроить Alert Manager для оповещения о критических событиях.

### Задание

В этой части проекта была выполнена настройка системы оповещения о критических событиях с использованием Alertmanager – компонента экосистемы Prometheus, отвечающего за приём алертов от Prometheus, их группировку, подавление дубликатов и отправку уведомлений в различные каналы (email, Telegram)

1. Развернуть Alert Manager как новый сервис в стеке монтиторинга.
Alertmanager был добавлен в стек мониторинга аналогично другим сервисам. В файл docker-compose.monitoring.yml была включена следующая секция:
![Alertmanager](screen/Part3.Alertmanager.png)

После обновления стека мониторинга сервис alertmanager стал доступен по адресу `http://192.168.56.10:9093`. Веб-интерфейс позволяет просматривать активные и исторические алерты, а также статус конфигурации.
![alertmanager](screen/Part3.Веб-интерфейс%20alertmanager.png)
![alertmanager](screen/Part3.%20статус%20конфигурации%20alertmanager.png)

2. Добавить следующие критические события:
   - доступная память меньше 100 Мб;
   - затраченная RAM больше 1 Гб;
   - использование CPU по сервису превышает 10%.
Правила алертинга описываются в файле `alerts.yml`, который был смонтирован в контейнер Prometheus (см. секцию `rule_files в prometheus.yml`). Все три требуемых события были определены как отдельные правила в группе `critical_events`.
![Структура файла alerts.yml](screen/Part3.Структура%20файла%20alerts.yml.png)

Пояснения:

`expr` – `PromQL-запрос`, определяющий условие срабатывания алерта.

`for: 2m` – алерт перейдёт в состояние `Firing` только если условие выполняется непрерывно в течение 2 минут. Это предотвращает ложные срабатывания при кратковременных пиках.

`labels` – дополнительные метки, которые можно использовать в `Alertmanager` для маршрутизации.

`annotations` – информация, включаемая в уведомление. Используются шаблоны: {{ $labels.instance }} подставляет значение метки instance, {{ $value }} – текущее значение метрики, функция humanize1024 преобразует байты в читаемый формат (KiB, MiB, GiB).

После добавления правил и перезапуска `Prometheus` алерты стали отображаться в интерфейсе Prometheus (/alerts) и могут быть отправлены в Alertmanager.
![Prometheus (/alerts)](screen/Part3.Prometheus%20(alerts).png)

3. Настроить получение оповещений через личные email и Телеграм.

Конфигурация Alertmanager задаётся в файле `alertmanager.yml`. В нём определены глобальные настройки, маршрутизация и получатели уведомлений.
![файл alertmanager.yml](screen/Part3.файл%20alertmanager.yml.png)

Пояснения по настройкам:

`smtp_auth_password` – это не обычный пароль от Gmail, а специальный пароль приложения, созданный в настройках аккаунта Google после включения двухфакторной аутентификации. Как его получить, описано ниже.

`route` – определяет, как группировать алерты и куда их направлять. Здесь все алерты направляются в один receiver email-telegram.

`telegram_configs` – встроенная поддержка Telegram, появившаяся в `Alertmanager` начиная с версии 0.16.0. Не требует дополнительных webhook-конфигураций.

`message` – шаблон сообщения в формате HTML (из-за parse_mode: HTML). Можно использовать переменные из алерта.

 #### Получение пароля приложения для Gmail
Так как для отправки писем через Gmail требуется пароль приложения (обычный пароль не подходит из-за двухфакторной аутентификации), была выполнена следующая процедура:

В аккаунте Google (linar.9207@gmail.com) включена двухфакторная аутентификация (если не была включена).

В разделе Безопасность → Пароли приложений создано новое приложение типа "Почта" для устройства "Компьютер".

Сгенерирован 16-значный пароль вида ilso ygtr pxus bumc .

Этот пароль был вставлен в поле `smtp_auth_password` (в конфиге пробелы сохранены для наглядности, но на самом деле пароль вводится без пробелов).

### Создание Telegram-бота и получение chat_id
Для уведомлений в Telegram был создан бот и получен его токен, а также идентификатор чата пользователя:

В `Telegram` найден `@BotFather`, отправлена команда `/newbot`.

Указано имя бота (например, My Monitoring Bot) и его username (например, Linar9207_bot).

После создания BotFather выдал токен: 8210914817:AAGFj3lsqg0IQwFueUR9HkykqXchHM8EI_c.

Для получения chat_id боту было отправлено сообщение /start, затем открыта ссылка в браузере:

text
https://api.telegram.org/bot8210914817:AAGFj3lsqg0IQwFueUR9HkykqXchHM8EI_c/getUpdates
В ответе JSON найден "chat":{"id":234681525,...}. Это значение и было использовано в конфиге.

### Проверка всех трёх правил алертинга
Чтобы убедиться, что все три критических события правильно настроены и отправляют уведомления на email и в Telegram, необходимо временно изменить пороги правил так, чтобы они гарантированно сработали. Для каждого правила мы выберем условие, которое будет истинно в текущей системе (с учётом реальных значений метрик). После проверки пороги будут возвращены к исходным значениям.

Приведём правила к следующему виду:
```
groups:
  - name: critical_events
    rules:
      - alert: LowFreeMemory
        expr: node_memory_MemFree_bytes < 150000000
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Свободная память на {{ $labels.instance }} ниже 150 МБ"
          description: "На узле {{ $labels.instance }} осталось только {{ $value | humanize1024 }} свободной памяти."

      - alert: HighMemoryUsage
        expr: container_memory_working_set_bytes{container_label_com_docker_stack_namespace="app"} > 300000000
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Использование памяти контейнера превысило 300 МБ"
          description: "Контейнер {{ $labels.container_label_com_docker_swarm_service_name }} использует {{ $value | humanize1024 }} памяти."

      - alert: HighCPUUsage
        expr: rate(container_cpu_usage_seconds_total{container_label_com_docker_stack_namespace="app"}[1m]) > 0.1
        for: 2m
        labels:
          severity: critical
        annotations:
          summary: "Высокая загрузка CPU"
          description: "Загрузка CPU контейнера {{ $labels.container_label_com_docker_swarm_service_name }} составляет {{ $value | humanize }} ядер (порог 0.1)."
```
Перезапуск Prometheus 
```
docker service update --force monitoring_prometheus
```

### Наблюдение за алертами
Открываем веб-интерфейс Prometheus: http://192.168.56.10:9090/alerts. Через некоторое время (до 30 секунд) должны появиться три алерта со статусом PENDING. Через 2 минуты они перейдут в FIRING.
![PENDING](screen/Part3.%20PENDING%20-alerts.png)
![FIRING](screen/Part3.FIRING-alerts.png)

### Проверка уведомлений
Email: Заходим в почтовый ящик linar.9207@gmail.com – должны прийти три письма (или одно сгруппированное, если алерты попали в одну группу).
![gmail](screen/Part3.gmail.png)

Telegram: Открываем чат с ботом @Linar9207_bot – должны прийти соответствующие сообщения.
![telegram](screen/Part3.Telegram.png)

После успешной проверки возвращаем исходные значения в alerts.yml