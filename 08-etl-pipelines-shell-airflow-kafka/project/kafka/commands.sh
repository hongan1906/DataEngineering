#!/usr/bin/env bash
# Steps for the Kafka part, in order (run each in its own terminal where noted).
# Kafka 3.x in KRaft mode (no ZooKeeper).
set -euo pipefail
KAFKA=${KAFKA:-$HOME/kafka_2.13-3.8.0}

# 1. Start Kafka (terminal 1)
#   cd $KAFKA
#   KAFKA_CLUSTER_ID=$(bin/kafka-storage.sh random-uuid)
#   bin/kafka-storage.sh format -t $KAFKA_CLUSTER_ID -c config/kraft/server.properties
#   bin/kafka-server-start.sh config/kraft/server.properties

# 2. Create the topic
"$KAFKA/bin/kafka-topics.sh" --create --if-not-exists --topic toll --bootstrap-server localhost:9092
"$KAFKA/bin/kafka-topics.sh" --describe --topic toll --bootstrap-server localhost:9092

# 3. MySQL table:            mysql -u root -p < livetolldata.sql
# 4. Python libraries:       pip install kafka-python mysql-connector-python
# 5. Producer (terminal 2):  python toll_traffic_generator.py --topic toll
# 6. Consumer (terminal 3):  MYSQL_PASSWORD=... python streaming_data_reader.py
# 7. Check rows in MySQL:    SELECT * FROM tolldata.livetolldata LIMIT 10;
