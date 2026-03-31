# Monitoring

## Chapter I

Application monitoring is an important part of any software development. Monitoring usually involves collecting and visualizing metrics and logs of both the application and the infrastructure in which the application is deployed. 

**Metrics** are numeric values that show the actual parameters and performance of the application. **Logs** are text records with important information about the progress of the application.

The combination of Prometheus and Grafana is in fact one of the most frequently used solutions for collecting and visualizing metrics in applications and distributed systems. Loki is a tool inspired by Prometheus for collecting textual logs.

## Part 1. Getting metrics and logs

### Task 

1. Use the Docker Swarm from the first project. 

2. Use the Micrometer library to write the following application metrics collectors: 
   - number of messages sent to rabbitmq;
   - number of messages processed in rabbitmq;
   - number of bookings;
   - number of requests received at the gateway;
   - number of user authorization requests received.

3. Add application logs using Loki.

4. Create a new stack for the Docker Swarm of services with Prometheus Server, Loki, node_exporter, blackbox_exporter, cAdvisor. Check receiving metrics on port 9090 via a browser.

## Part 2. Visualization

### Task

1. Deploy Grafana as a new service in the monitoring stack.

2. Add a dashboard with the following metrics to Grafana:
   - number of nodes;
   - number of containers;
   - number of stacks;
   - CPU usage for services;
   - CPU usage for cores and nodes;
   - spent RAM;
   - available and used memory;
   - number of CPUs;
   - google.com availability;
   - number of messages sent to rabbitmq;
   - number of messages processed in rabbitmq;
   - number of bookings;
   - number of requests received at the gateway;
   - number of user authorization requests received;
   - application logs.

## Part 3. Critical event monitoring

### Task 

1. Deploy Alert Manager as a new service in the monitored stack.

2. Add the following critical events:
   - available memory is less than 100 MB;
   - used RAM is more than 1 GB;
   - CPU usage for the service exceeds 10%.

3. Configure notifications via personal email and Telegram.
