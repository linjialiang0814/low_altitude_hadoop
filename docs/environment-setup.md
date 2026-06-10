# WSL2 Ubuntu 环境搭建指南

本文档用于指导本项目在 Windows + WSL2 Ubuntu 环境下搭建基础大数据开发环境。项目初期目标是先跑通一条最小可执行链路：

```text
Python 生成数据
→ HDFS 存储
→ Hive 建表分析
→ MapReduce / Spark 计算
→ MySQL 存储结果
→ Spring Boot / Vue 展示
```

因此，环境搭建优先级如下：

1. Ubuntu 基础环境
2. JDK
3. SSH
4. Hadoop: HDFS + YARN + MapReduce
5. MySQL
6. Hive
7. Spark
8. Maven、Python、Node.js

Kafka、HBase、Redis、DolphinScheduler 等组件暂时不作为第一阶段必装项，等核心链路跑通后再扩展。

## 1. 项目锁定版本

本项目以“兼容稳定、便于复现、适合课程/毕设演示”为优先原则，不追求所有组件使用最新版本。推荐锁定如下版本：

| 组件 | 推荐版本 | 说明 |
| --- | --- | --- |
| Ubuntu | 22.04 LTS | 最推荐。24.04 LTS 可用，26.04 不建议作为首选 |
| JDK | JDK 8 | Hive 3.1.3 对 Java 8 最稳；Java 11 下 Hive CLI 可能出现 URLClassLoader 兼容问题 |
| Hadoop | 3.3.6 | 稳定、资料多、与 Java 11 运行时兼容 |
| Hive | 3.1.3 | Hive 3 经典稳定版本，适合 Hadoop 数仓学习 |
| Spark | 3.5.6-bin-hadoop3 | Spark 3.5 最新维护线之一，支持 Java 8/11/17 |
| Scala | 2.12.x | 使用 Spark 预编译包自带 Scala 2.12 生态 |
| MySQL | 8.0.x | 用于 Hive Metastore 和项目结果库 |
| Python | 3.10.x | Ubuntu 22.04 默认版本，适合数据模拟 |
| Maven | 3.6.3+ | 用于 Java / Spring Boot / MapReduce 构建 |
| Node.js | 22 LTS | 用于 Vue 前端，Node 20 已接近或进入 EOL |
| Spring Boot | 2.7.x | 后端可单独使用 Java 11；大数据组件优先使用 JDK 8 |

如果你已经使用 Ubuntu 26.04，也可以尝试继续配置，但需要额外注意 JDK 版本切换和软件包兼容问题。为了降低排错成本，建议将 WSL2 发行版降到 Ubuntu 22.04 LTS；如果你希望使用更新系统，则选择 Ubuntu 24.04 LTS，而不是 26.04。

## 2. WSL2 使用注意事项

如果你刚开始使用 WSL2，可以先理解一个核心事实：WSL2 中的 Ubuntu 有自己独立的 Linux 文件系统，同时也可以访问 Windows 文件系统。两边能互相访问，但性能和适用场景不同。

### 2.1 应该从哪里启动 WSL2

推荐直接从 Windows 终端启动 Ubuntu：

```powershell
wsl
```

如果你安装了多个 WSL 发行版，可以查看：

```powershell
wsl -l -v
```

启动指定发行版，例如：

```powershell
wsl -d Ubuntu-22.04
```

进入 WSL 后，默认通常会进入你的 Linux 用户家目录：

```bash
/home/你的用户名
```

可以用下面命令确认当前所在目录：

```bash
pwd
```

如果显示类似下面这样，说明你在 Linux 文件系统中：

```text
/home/lin
```

如果显示类似下面这样，说明你在 Windows 磁盘挂载目录中：

```text
/mnt/c/Users/lin/Desktop
```

### 2.2 文件应该保存在哪里

强烈建议把 Hadoop、Hive、Spark、MySQL 数据目录，以及后续项目运行产生的大量数据，放在 WSL2 的 Linux 文件系统中，例如：

```text
/opt/bigdata
/home/lin/projects
/home/lin/data
```

不建议把 Hadoop 组件或 HDFS 数据目录放在 Windows 挂载路径下，例如：

```text
/mnt/c/Users/lin/Desktop
/mnt/d/bigdata
```

原因是 Hadoop、Hive、Spark 会频繁读写小文件、权限和元数据。放在 `/mnt/c` 下面可能出现性能慢、权限行为不一致、符号链接异常等问题。

推荐目录规划：

```text
/opt/bigdata                  # Hadoop、Hive、Spark 等大数据组件
/home/lin/projects            # 项目源代码
/home/lin/data                # 临时数据、样例数据
/home/lin/logs                # 自己额外保存的日志
```

如果你的 Linux 用户名不是 `lin`，请替换成自己的用户名。

### 2.3 Windows 和 WSL2 文件系统的关系

在 WSL2 中访问 Windows C 盘：

```bash
cd /mnt/c
```

Windows 桌面路径通常对应：

```bash
/mnt/c/Users/你的Windows用户名/Desktop
```

反过来，在 Windows 文件资源管理器中访问 WSL2 文件，可以在地址栏输入：

```text
\\wsl$
```

或者：

```text
\\wsl.localhost
```

然后进入对应的 Ubuntu 发行版。

例如：

```text
\\wsl.localhost\Ubuntu-22.04\home\lin
```

注意：可以偶尔从 Windows 文件资源管理器查看或复制 WSL 文件，但不建议用 Windows 工具直接频繁修改 Hadoop、Hive、Spark 的配置和数据目录。更推荐在 WSL 终端中使用 `vim`、`nano`、`code` 或命令行工具编辑。

### 2.4 本项目代码放在哪里

当前项目在 Windows 路径：

```text
C:\Users\lin\Desktop\hadoop_project
```

在 WSL2 中对应：

```bash
/mnt/c/Users/lin/Desktop/hadoop_project
```

这个路径适合用来保存文档、代码和普通脚本。但当开始运行 Hadoop、Hive、Spark 后，建议将项目复制一份到 WSL2 的 Linux 文件系统中开发和运行：

```bash
mkdir -p ~/projects
cp -r /mnt/c/Users/lin/Desktop/hadoop_project ~/projects/
cd ~/projects/hadoop_project
```

之后项目开发主路径建议使用：

```text
/home/lin/projects/hadoop_project
```

这样做的好处是：

- Hadoop/Spark 读写本地文件更快。
- Linux 权限、软链接、脚本执行行为更稳定。
- 避免 Windows 与 Linux 换行符、权限、文件监听造成的问题。

如果你希望 Windows 和 WSL 两边都方便编辑，可以用 VS Code 的 Remote - WSL 插件打开 Linux 内部项目目录。

### 2.5 Windows 与 WSL2 之间复制文件

从 Windows 项目目录复制到 WSL：

```bash
mkdir -p ~/projects
cp -r /mnt/c/Users/lin/Desktop/hadoop_project ~/projects/
```

从 WSL 项目目录复制回 Windows 桌面：

```bash
cp -r ~/projects/hadoop_project /mnt/c/Users/lin/Desktop/hadoop_project_from_wsl
```

如果只是上传文件到 HDFS，推荐先进入 WSL 内部项目目录，再执行：

```bash
hdfs dfs -put data-samples /data/low_altitude/
```

### 2.6 WSL2 的服务不会总是自动启动

WSL2 不是完整传统虚拟机，很多服务不会在开机后自动启动。每次重启电脑或关闭 WSL 后，可能需要手动启动：

```bash
sudo service ssh start
sudo service mysql start
start-dfs.sh
start-yarn.sh
```

查看 WSL 是否还在运行：

```powershell
wsl -l -v
```

关闭所有 WSL 实例：

```powershell
wsl --shutdown
```

这在 Hadoop 或端口状态异常时很有用。关闭后重新打开 Ubuntu，再按顺序启动服务。

### 2.7 端口访问方式

在 WSL2 中启动的 Web 服务，大多数情况下可以直接从 Windows 浏览器用 `localhost` 访问，例如：

```text
http://localhost:9870
http://localhost:8088
```

如果访问失败，可以在 WSL 中确认服务是否监听：

```bash
netstat -tunlp | grep 9870
netstat -tunlp | grep 8088
```

也可以查看 WSL 的 IP：

```bash
hostname -I
```

然后在 Windows 浏览器尝试：

```text
http://WSL_IP:9870
```

### 2.8 路径和换行符注意事项

Linux 路径使用 `/`，Windows 路径使用 `\`。在 WSL 中不要写 Windows 风格路径，例如：

```text
C:\Users\lin\Desktop
```

应该写成：

```bash
/mnt/c/Users/lin/Desktop
```

Shell 脚本建议使用 Linux 换行符 LF。如果脚本从 Windows 复制过来后无法执行，可以安装并使用 `dos2unix`：

```bash
sudo apt install -y dos2unix
dos2unix scripts/*.sh
```

脚本执行前需要增加执行权限：

```bash
chmod +x scripts/*.sh
```

### 2.9 推荐日常工作流

推荐你以后按这个方式工作：

```text
1. 从 Windows Terminal 启动 Ubuntu-22.04
2. 进入 /home/lin/projects/hadoop_project
3. 启动 ssh、mysql、hdfs、yarn
4. 在 WSL 内运行 Python、Hive、Spark、Maven 等命令
5. 在 Windows 浏览器访问 Hadoop / YARN Web UI
6. 用 VS Code Remote - WSL 编辑 Linux 项目目录
```

示例命令：

```bash
cd ~/projects/hadoop_project
sudo service ssh start
sudo service mysql start
start-dfs.sh
start-yarn.sh
```

## 3. WSL2 Ubuntu 基础准备

进入 Ubuntu 后，先更新软件源：

```bash
sudo apt update
sudo apt upgrade -y
```

安装常用工具：

```bash
sudo apt install -y vim wget curl tar unzip net-tools openssh-server git
```

建议创建统一的软件安装目录：

```bash
sudo mkdir -p /opt/bigdata
sudo chown -R $USER:$USER /opt/bigdata
```

后续 Hadoop、Hive、Spark 都建议安装到：

```text
/opt/bigdata
```

## 4. 安装 JDK

本项目大数据环境推荐优先使用 JDK 8。原因是 Hadoop 3.3.x、Hive 3.1.3、Spark 3.5.x 都可以运行在 Java 8 上，而 Hive 3.1.3 的旧 CLI 在 Java 11 下可能出现 `ClassCastException: AppClassLoader cannot be cast to URLClassLoader`。

```bash
sudo apt install -y openjdk-8-jdk
```

如果 Ubuntu 软件源中没有 `openjdk-8-jdk`，建议使用 Temurin JDK 8、Zulu JDK 8 或 SDKMAN 安装 JDK 8。不要用系统默认的 JDK 21 / JDK 25 运行 Hive 3.1.3。

如果系统里同时安装了多个 JDK，可以切换：

```bash
sudo update-alternatives --config java
sudo update-alternatives --config javac
```

查看 Java 安装路径：

```bash
readlink -f $(which java)
```

常见路径示例：

```text
/usr/lib/jvm/java-8-openjdk-amd64
/usr/lib/jvm/java-11-openjdk-amd64
```

编辑环境变量：

```bash
vim ~/.bashrc
```

追加以下内容，根据你的实际 JDK 路径调整：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export PATH=$JAVA_HOME/bin:$PATH
```

让配置生效：

```bash
source ~/.bashrc
```

验证：

```bash
java -version
echo $JAVA_HOME
```

## 5. 配置 SSH 免密登录

Hadoop 伪分布式模式需要 SSH 到本机。

启动 SSH 服务：

```bash
sudo service ssh start
```

生成密钥：

```bash
ssh-keygen -t rsa -P "" -f ~/.ssh/id_rsa
```

写入授权文件：

```bash
cat ~/.ssh/id_rsa.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

验证：

```bash
ssh localhost
```

如果首次连接提示确认，输入 `yes`。成功进入后输入：

```bash
exit
```

## 6. 安装 Hadoop

进入安装目录：

```bash
cd /opt/bigdata
```

下载 Hadoop：

```bash
wget https://downloads.apache.org/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz
```

解压：

```bash
tar -zxvf hadoop-3.3.6.tar.gz
ln -s hadoop-3.3.6 hadoop
```

配置环境变量：

```bash
vim ~/.bashrc
```

追加：

```bash
export HADOOP_HOME=/opt/bigdata/hadoop
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH
```

生效：

```bash
source ~/.bashrc
```

验证：

```bash
hadoop version
```

## 7. Hadoop 配置文件

进入配置目录：

```bash
cd $HADOOP_HOME/etc/hadoop
```

### 7.1 配置 hadoop-env.sh

编辑：

```bash
vim hadoop-env.sh
```

设置 `JAVA_HOME`：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
```

如果你的 JDK 8 安装路径不同，则改成实际路径。

### 7.2 配置 core-site.xml

```bash
vim core-site.xml
```

内容：

```xml
<configuration>
    <property>
        <name>fs.defaultFS</name>
        <value>hdfs://localhost:9000</value>
    </property>
    <property>
        <name>hadoop.tmp.dir</name>
        <value>/opt/bigdata/hadoop/tmp</value>
    </property>
</configuration>
```

### 7.3 配置 hdfs-site.xml

```bash
vim hdfs-site.xml
```

内容：

```xml
<configuration>
    <property>
        <name>dfs.replication</name>
        <value>1</value>
    </property>
    <property>
        <name>dfs.namenode.name.dir</name>
        <value>file:/opt/bigdata/hadoop/data/name</value>
    </property>
    <property>
        <name>dfs.datanode.data.dir</name>
        <value>file:/opt/bigdata/hadoop/data/data</value>
    </property>
</configuration>
```

### 7.4 配置 mapred-site.xml

如果文件不存在，先复制模板：

```bash
cp mapred-site.xml.template mapred-site.xml
```

编辑：

```bash
vim mapred-site.xml
```

内容：

```xml
<configuration>
    <property>
        <name>mapreduce.framework.name</name>
        <value>yarn</value>
    </property>
    <property>
        <name>yarn.app.mapreduce.am.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
    <property>
        <name>mapreduce.map.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
    <property>
        <name>mapreduce.reduce.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
</configuration>
```

### 7.5 配置 yarn-site.xml

```bash
vim yarn-site.xml
```

内容：

```xml
<configuration>
    <property>
        <name>yarn.nodemanager.aux-services</name>
        <value>mapreduce_shuffle</value>
    </property>
    <property>
        <name>yarn.resourcemanager.hostname</name>
        <value>localhost</value>
    </property>
</configuration>
```

## 8. 启动并验证 Hadoop

首次启动前格式化 NameNode：

```bash
hdfs namenode -format
```

启动 HDFS：

```bash
start-dfs.sh
```

启动 YARN：

```bash
start-yarn.sh
```

查看进程：

```bash
jps
```

正常情况下应看到类似进程：

```text
NameNode
DataNode
SecondaryNameNode
ResourceManager
NodeManager
```

创建 HDFS 目录：

```bash
hdfs dfs -mkdir -p /user/$USER
hdfs dfs -mkdir -p /data/low_altitude
```

上传测试文件：

```bash
echo "hello hadoop" > ~/hadoop-test.txt
hdfs dfs -put ~/hadoop-test.txt /data/low_altitude/
hdfs dfs -ls /data/low_altitude/
hdfs dfs -cat /data/low_altitude/hadoop-test.txt
```

运行 MapReduce 示例：

```bash
hadoop jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /data/low_altitude/hadoop-test.txt /tmp/wordcount-output
hdfs dfs -cat /tmp/wordcount-output/part-r-00000
```

停止服务：

```bash
stop-yarn.sh
stop-dfs.sh
```

## 9. 安装 MySQL

Hive Metastore 建议使用 MySQL 存储元数据。

安装：

```bash
sudo apt install -y mysql-server
```

启动：

```bash
sudo service mysql start
```

进入 MySQL：

```bash
sudo mysql
```

创建 Hive 元数据库和用户：

```sql
CREATE DATABASE hive_metastore DEFAULT CHARACTER SET utf8mb4;
CREATE USER 'hive'@'localhost' IDENTIFIED BY 'hive123456';
GRANT ALL PRIVILEGES ON hive_metastore.* TO 'hive'@'localhost';
FLUSH PRIVILEGES;
```

创建项目结果库：

```sql
CREATE DATABASE low_altitude_logistics DEFAULT CHARACTER SET utf8mb4;
```

退出：

```sql
exit;
```

验证：

```bash
mysql -uhive -p
```

输入密码：

```text
hive123456
```

## 10. 安装 Hive

进入安装目录：

```bash
cd /opt/bigdata
```

下载 Hive：

```bash
wget https://archive.apache.org/dist/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz
```

解压：

```bash
tar -zxvf apache-hive-3.1.3-bin.tar.gz
ln -s apache-hive-3.1.3-bin hive
```

配置环境变量：

```bash
vim ~/.bashrc
```

追加：

```bash
export HIVE_HOME=/opt/bigdata/hive
export PATH=$HIVE_HOME/bin:$PATH
```

生效：

```bash
source ~/.bashrc
```

下载 MySQL JDBC 驱动并放到 Hive lib 目录：

```bash
cd /opt/bigdata
wget https://dev.mysql.com/get/Downloads/Connector-J/mysql-connector-j-8.4.0.tar.gz
tar -zxvf mysql-connector-j-8.4.0.tar.gz
cp mysql-connector-j-8.4.0/mysql-connector-j-8.4.0.jar $HIVE_HOME/lib/
```

## 11. 配置 Hive

进入配置目录：

```bash
cd $HIVE_HOME/conf
```

复制模板：

```bash
cp hive-env.sh.template hive-env.sh
```

编辑 `hive-env.sh`：

```bash
vim hive-env.sh
```

追加或修改：

```bash
export HADOOP_HOME=/opt/bigdata/hadoop
export HIVE_CONF_DIR=/opt/bigdata/hive/conf
```

编辑 `hive-site.xml`：

```bash
vim hive-site.xml
```

不要直接把 `hive-default.xml.template` 复制成 `hive-site.xml`。Hive 3.1.3 的完整模板中可能包含某些 XML 解析不兼容内容，初始化 Metastore 时容易报 `Illegal character entity`。这里直接新建一个最小配置文件即可：

```xml
<configuration>
    <property>
        <name>javax.jdo.option.ConnectionURL</name>
        <value>jdbc:mysql://localhost:3306/hive_metastore?createDatabaseIfNotExist=true&amp;useSSL=false&amp;allowPublicKeyRetrieval=true&amp;serverTimezone=Asia/Shanghai</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionDriverName</name>
        <value>com.mysql.cj.jdbc.Driver</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionUserName</name>
        <value>hive</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionPassword</name>
        <value>hive123456</value>
    </property>
    <property>
        <name>hive.metastore.warehouse.dir</name>
        <value>/user/hive/warehouse</value>
    </property>
    <property>
        <name>hive.exec.scratchdir</name>
        <value>/tmp/hive</value>
    </property>
</configuration>
```

创建 Hive 在 HDFS 上需要的目录：

```bash
start-dfs.sh
hdfs dfs -mkdir -p /user/hive/warehouse
hdfs dfs -mkdir -p /tmp/hive
hdfs dfs -chmod -R 777 /tmp/hive
hdfs dfs -chmod -R 777 /user/hive/warehouse
```

初始化 Hive Metastore：

```bash
schematool -dbType mysql -initSchema
```

验证 Hive：

```bash
hive
```

进入 Hive 后执行：

```sql
SHOW DATABASES;
CREATE DATABASE low_altitude_logistics;
SHOW DATABASES;
```

退出：

```sql
exit;
```

## 12. 安装 Spark

进入安装目录：

```bash
cd /opt/bigdata
```

下载 Spark。注意选择 `pre-built for Apache Hadoop 3` 的版本：

```bash
wget https://downloads.apache.org/spark/spark-3.5.6/spark-3.5.6-bin-hadoop3.tgz
```

如果该版本下载链接失效，可以到 Apache Spark 官网选择最新的 Spark 3.5.x Hadoop 3 预编译包。

解压：

```bash
tar -zxvf spark-3.5.6-bin-hadoop3.tgz
ln -s spark-3.5.6-bin-hadoop3 spark
```

配置环境变量：

```bash
vim ~/.bashrc
```

追加：

```bash
export SPARK_HOME=/opt/bigdata/spark
export PATH=$SPARK_HOME/bin:$SPARK_HOME/sbin:$PATH
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
```

生效：

```bash
source ~/.bashrc
```

验证：

```bash
spark-submit --version
```

本地模式测试：

```bash
spark-submit \
  --class org.apache.spark.examples.SparkPi \
  $SPARK_HOME/examples/jars/spark-examples_2.12-*.jar \
  10
```

YARN 模式测试前，确保 Hadoop 和 YARN 已启动：

```bash
start-dfs.sh
start-yarn.sh
```

运行：

```bash
spark-submit \
  --master yarn \
  --deploy-mode client \
  --class org.apache.spark.examples.SparkPi \
  $SPARK_HOME/examples/jars/spark-examples_2.12-*.jar \
  10
```

## 13. 安装 Maven

```bash
sudo apt install -y maven
```

验证：

```bash
mvn -version
```

## 14. 安装 Python 依赖

Ubuntu 通常自带 Python 3。验证：

```bash
python3 --version
pip3 --version
```

如果没有 pip：

```bash
sudo apt install -y python3-pip
```

后续数据生成模块常用依赖：

```bash
pip3 install pandas numpy faker
```

## 15. 安装 Node.js

推荐使用 Node.js 18 或 20。

使用 apt 安装可能版本较旧，推荐使用 nvm：

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
source ~/.bashrc
nvm install 18
nvm use 18
```

验证：

```bash
node -v
npm -v
```

## 16. Web UI 地址

Hadoop 和 Spark 启动后，可在 Windows 浏览器访问以下地址：

| 服务 | 地址 |
| --- | --- |
| HDFS NameNode | http://localhost:9870 |
| YARN ResourceManager | http://localhost:8088 |
| Spark Application UI | 运行 Spark 任务时通常显示在控制台日志中 |

如果 Windows 浏览器无法访问，请先确认 WSL2 中服务已启动，并检查端口：

```bash
netstat -tunlp | grep 9870
netstat -tunlp | grep 8088
```

## 17. 常用启动命令

启动 SSH：

```bash
sudo service ssh start
```

启动 MySQL：

```bash
sudo service mysql start
```

启动 Hadoop：

```bash
start-dfs.sh
start-yarn.sh
```

启动 Hive：

```bash
hive
```

停止 Hadoop：

```bash
stop-yarn.sh
stop-dfs.sh
```

## 18. 推荐验证清单

完成环境搭建后，至少确认以下命令可以正常运行：

```bash
java -version
hadoop version
jps
hdfs dfs -ls /
hadoop jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /data/low_altitude/hadoop-test.txt /tmp/wordcount-output-2
mysql -uhive -p
hive -e "SHOW DATABASES;"
spark-submit --version
spark-submit --class org.apache.spark.examples.SparkPi $SPARK_HOME/examples/jars/spark-examples_2.12-*.jar 10
mvn -version
python3 --version
node -v
```

只要以上命令基本通过，就可以开始进入项目第一阶段：数据字段设计和 Python 数据模拟程序开发。

## 19. 注意事项

- WSL2 中的 Linux 文件系统性能通常好于直接操作 `/mnt/c` 下的 Windows 文件。大数据组件建议安装在 Linux 路径，例如 `/opt/bigdata`。
- Hadoop 首次格式化 NameNode 只需要执行一次。后续不要随意重复执行 `hdfs namenode -format`，否则可能导致已有 HDFS 元数据被清空。
- 如果 `jps` 看不到 Hadoop 进程，优先检查 SSH、JAVA_HOME 和 XML 配置。
- 如果 Hive 初始化失败，优先检查 MySQL 是否启动、JDBC 驱动是否放入 `$HIVE_HOME/lib`、`hive-site.xml` 中密码是否正确。
- 如果 Spark on YARN 失败，优先检查 YARN 是否启动、`HADOOP_CONF_DIR` 是否正确。
- 第一阶段不建议同时安装太多组件。先跑通 HDFS、Hive、Spark，再逐步扩展 Kafka、HBase 和调度系统。

## 20. 常见问题排查

### 20.1 hadoop version 提示 command not found

如果执行：

```bash
hadoop version
```

提示：

```text
command not found
```

通常说明 Hadoop 的 `bin` 目录没有加入当前终端的 `PATH`，或者环境变量配置没有生效。

先确认 Hadoop 是否真的解压到了推荐目录：

```bash
ls -l /opt/bigdata
ls -l /opt/bigdata/hadoop
ls -l /opt/bigdata/hadoop/bin/hadoop
```

如果 `/opt/bigdata/hadoop` 不存在，但存在 `/opt/bigdata/hadoop-3.3.6`，创建软链接：

```bash
cd /opt/bigdata
ln -s hadoop-3.3.6 hadoop
```

检查环境变量：

```bash
echo $HADOOP_HOME
echo $PATH
```

正常情况下，`HADOOP_HOME` 应该输出：

```text
/opt/bigdata/hadoop
```

`PATH` 中应该包含：

```text
/opt/bigdata/hadoop/bin
/opt/bigdata/hadoop/sbin
```

如果没有，编辑 `~/.bashrc`：

```bash
vim ~/.bashrc
```

确认追加了以下内容：

```bash
export HADOOP_HOME=/opt/bigdata/hadoop
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH
```

保存后，让配置在当前终端生效：

```bash
source ~/.bashrc
```

再次验证：

```bash
which hadoop
hadoop version
```

如果 `source ~/.bashrc` 后仍然不生效，可以直接临时执行：

```bash
export HADOOP_HOME=/opt/bigdata/hadoop
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH
hadoop version
```

如果临时执行后成功，说明 Hadoop 本身没问题，只是 `~/.bashrc` 配置没有被正确加载。可以关闭当前 WSL 终端，重新打开 Ubuntu 后再验证：

```bash
hadoop version
```

还可以检查当前 shell：

```bash
echo $SHELL
```

如果你使用的不是 bash，而是 zsh，需要把同样的环境变量写入 `~/.zshrc`。

### 20.2 MapReduce 示例报错找不到 MRAppMaster

如果运行 WordCount 示例时出现：

```text
Error: Could not find or load main class org.apache.hadoop.mapreduce.v2.app.MRAppMaster
Caused by: java.lang.ClassNotFoundException: org.apache.hadoop.mapreduce.v2.app.MRAppMaster
```

说明任务已经提交到 YARN，但 YARN 容器中没有正确拿到 MapReduce 的运行类路径。通常是 `mapred-site.xml` 缺少 `HADOOP_MAPRED_HOME` 相关配置。

编辑：

```bash
vim $HADOOP_HOME/etc/hadoop/mapred-site.xml
```

确认内容包含：

```xml
<configuration>
    <property>
        <name>mapreduce.framework.name</name>
        <value>yarn</value>
    </property>
    <property>
        <name>yarn.app.mapreduce.am.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
    <property>
        <name>mapreduce.map.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
    <property>
        <name>mapreduce.reduce.env</name>
        <value>HADOOP_MAPRED_HOME=/opt/bigdata/hadoop</value>
    </property>
</configuration>
```

如果你的 Hadoop 安装路径不是 `/opt/bigdata/hadoop`，请改成自己的实际路径。可以用下面命令确认：

```bash
echo $HADOOP_HOME
```

修改后重启 YARN：

```bash
stop-yarn.sh
start-yarn.sh
```

如果不确定配置是否完全生效，也可以一起重启 HDFS：

```bash
stop-yarn.sh
stop-dfs.sh
start-dfs.sh
start-yarn.sh
```

删除上一次失败任务产生的输出目录。Hadoop 输出目录必须不存在：

```bash
hdfs dfs -rm -r /tmp/wordcount-output
```

重新运行：

```bash
hadoop jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /data/low_altitude/hadoop-test.txt /tmp/wordcount-output
hdfs dfs -cat /tmp/wordcount-output/part-r-00000
```

### 20.3 初始化 Hive Metastore 报 Illegal character entity

如果执行：

```bash
schematool -dbType mysql -initSchema
```

出现类似错误：

```text
WstxParsingException: Illegal character entity
file:/opt/bigdata/apache-hive-3.1.3-bin/conf/hive-site.xml
```

通常说明 `hive-site.xml` 中存在非法 XML 字符。最常见原因是执行了：

```bash
cp hive-default.xml.template hive-site.xml
```

然后只在完整模板上局部修改。Hive 3.1.3 的完整模板内容很多，其中可能包含 XML 解析不兼容内容。推荐直接删除当前 `hive-site.xml`，重新写一个最小配置。

先备份旧文件：

```bash
cd $HIVE_HOME/conf
mv hive-site.xml hive-site.xml.bak
```

重新创建：

```bash
vim hive-site.xml
```

写入：

```xml
<configuration>
    <property>
        <name>javax.jdo.option.ConnectionURL</name>
        <value>jdbc:mysql://localhost:3306/hive_metastore?createDatabaseIfNotExist=true&amp;useSSL=false&amp;allowPublicKeyRetrieval=true&amp;serverTimezone=Asia/Shanghai</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionDriverName</name>
        <value>com.mysql.cj.jdbc.Driver</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionUserName</name>
        <value>hive</value>
    </property>
    <property>
        <name>javax.jdo.option.ConnectionPassword</name>
        <value>hive123456</value>
    </property>
    <property>
        <name>hive.metastore.warehouse.dir</name>
        <value>/user/hive/warehouse</value>
    </property>
    <property>
        <name>hive.exec.scratchdir</name>
        <value>/tmp/hive</value>
    </property>
</configuration>
```

注意 JDBC URL 中的 `&` 必须写成 XML 转义形式：

```text
&amp;
```

不能直接写成：

```text
&
```

然后重新初始化：

```bash
schematool -dbType mysql -initSchema
```

日志中的 SLF4J multiple bindings 一般只是警告，不是本次失败的根因，可以暂时忽略。

### 20.4 启动 hive 报 AppClassLoader cannot be cast to URLClassLoader

如果执行：

```bash
hive
```

出现：

```text
ClassCastException: class jdk.internal.loader.ClassLoaders$AppClassLoader cannot be cast to class java.net.URLClassLoader
```

说明当前 Hive 3.1.3 正在使用 Java 11 或更高版本运行。Hive 3.1.3 的旧 CLI 对 Java 9+ 的类加载器变化兼容不好，推荐切换到 JDK 8。

先确认当前 Java 版本：

```bash
java -version
echo $JAVA_HOME
```

如果显示 Java 11、17、21、25 等版本，需要安装并切换到 JDK 8。

如果系统源支持：

```bash
sudo apt install -y openjdk-8-jdk
```

切换默认 Java：

```bash
sudo update-alternatives --config java
sudo update-alternatives --config javac
```

选择 JDK 8 对应编号。

然后修改 `~/.bashrc`：

```bash
vim ~/.bashrc
```

确保：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export PATH=$JAVA_HOME/bin:$PATH
```

同时修改 Hadoop 的 `hadoop-env.sh`：

```bash
vim $HADOOP_HOME/etc/hadoop/hadoop-env.sh
```

确保：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
```

生效：

```bash
source ~/.bashrc
```

重新验证：

```bash
java -version
hadoop version
hive
```

如果你的 Ubuntu 版本无法直接安装 `openjdk-8-jdk`，可以使用 Temurin JDK 8、Zulu JDK 8 或 SDKMAN 安装 JDK 8。安装完成后，把 `JAVA_HOME` 指向实际的 JDK 8 路径即可。
