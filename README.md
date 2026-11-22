# Helios

[![Status: Work in Progress](https://img.shields.io/badge/Status-Work_in_Progress_(WIP)-f59e0b?style=for-the-badge)](https://github.com)
[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![Oracle Database](https://img.shields.io/badge/Oracle_ADW-26ai-F80000?style=for-the-badge&logo=oracle&logoColor=white)](https://www.oracle.com/database/)
[![Oracle APEX](https://img.shields.io/badge/Oracle_APEX-26.x-E84335?style=for-the-badge&logo=oracle&logoColor=white)](https://apex.oracle.com/)
[![Apache Airflow](https://img.shields.io/badge/Apache_Airflow-2.10+-017CEE?style=for-the-badge&logo=apache-airflow&logoColor=white)](https://airflow.apache.org/)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)

> [!NOTE]
> **Project Status: Work in Progress (WIP)**  
> This project is currently under active development. Architecture, pipelines, and platform features are subject to ongoing development and improvements.

**Helios** is an end-to-end data analytics platform combining modern **Data Engineering**, cloud **Data Warehousing**, and business intelligence (**Oracle APEX**) powered by global power sector transition and decarbonization data from the **Ember Energy API**.

The project implements an enterprise-grade **ELT (Extract-Load-Transform)** pipeline: from REST API extraction, local Bronze Lake storage, and idempotent batch loading into an Oracle Autonomous Data Warehouse (ADW) staging area, to dimensional star modeling in PL/SQL, responsive APEX dashboards, and planned automated executive insights.

---

## 🏛️ System Architecture

```mermaid
flowchart LR
    subgraph Source["Data Source"]
        EmberAPI["Ember Energy API (v1 REST)\n- Electricity Generation\n- Installed Capacity\n- Carbon Intensity\n- Demand & Emissions"]
    end

    subgraph Ingestion["Ingestion & Bronze Lake (Python)"]
        PyClient["ember_client.py\n(requests / standard library)"]
        BronzeLake["🥉 Bronze Data Lake\n(data/raw/*.json)\nRaw 1:1 JSON payloads & Watermarks"]
        StgLoader["StagingLoader\n(python-oracledb mTLS)"]
    end

    subgraph DWH["Cloud Data Warehouse (Oracle ADW & PL/SQL)"]
        STG["Staging Area\n(HELIOS_STG.STG_EMBER_*)"]
        PKG_ELT["PL/SQL Orchestration\n(PKG_EMBER_ELT)"]
        CORE["Star Schema DWH (HELIOS_CORE)\n- DIM_ENTITY, DIM_SERIES, DIM_PERIOD\n- FACT_GENERATION, FACT_CAPACITY\n- FACT_CARBON_INTENSITY, FACT_DEMAND\n- FACT_EMISSIONS"]
        VIEWS["SmartDB Views (SQL Macro)\n(V_FACT_*, PKG_APEX_QUERIES)"]
        LOGGER["Logger (HELIOS_LOGGER)\n(OraOpenSource Logger 3.1.1)"]
    end

    subgraph Presentation["Presentation & Analytics Layer"]
        APEX["Oracle APEX Dashboard\n- Executive KPI Cards, JET Charts\n- System Logs & Admin Control"]
        AI["AI Executive Insights (Roadmap / WIP)\n- Narrative Summaries & Chatbot"]
    end

    EmberAPI -->|REST / JSON| PyClient
    PyClient -->|Raw write| BronzeLake
    BronzeLake -->|Batch Insert / executemany| StgLoader
    StgLoader -->|Idempotent DML| STG
    STG --> PKG_ELT
    PKG_ELT -->|Idempotent MERGE| CORE
    CORE --> VIEWS
    PKG_ELT -.->|Telemetry & Errors| LOGGER
    VIEWS --> APEX
    VIEWS -.->|Planned Integration| AI
    LOGGER --> APEX
```

---

## 🚀 Technology Stack

| Layer / Responsibility | Technologies & Tools | Project Application |
|---|---|---|
| **Extraction & Ingestion** | **Python 3.11+**, `requests`, `python-dotenv` | HTTP client with retry and backoff handling, incremental temporal watermark state tracking. |
| **Database & DWH** | **Oracle Autonomous Data Warehouse (26ai)** | Relational data warehouse on Oracle Cloud Infrastructure (OCI Always Free), star schema, 4-schema least-privilege security model (`HELIOS_STG`, `HELIOS_CORE`, `HELIOS_APEX`, `HELIOS_LOGGER`). |
| **Database Connectivity** | `python-oracledb` (Thin mode + mTLS) | High-performance batch data loading (`executemany`) utilizing Oracle Wallet without requiring local Oracle Client installation. |
| **DWH Transformation & Business Logic** | **Oracle SQL & PL/SQL** | Idempotent `MERGE` pipelines, window analytical functions (`LAG`, `LEAD`, `RATIO_TO_REPORT`), SmartDB views, and SQL Macro table providers. |
| **Logging & Telemetry** | **OraOpenSource Logger 3.1.1** | PL/SQL code instrumentation, hierarchical scope tracking, parameter logging, call stack capture, and zero unhandled exception policy. |
| **Workflow Orchestration** | **Apache Airflow 2.10+**, Docker Compose | Multi-dataset parallel extraction DAGs (TaskFlow API), task dependency management, scheduling, and containerized deployment. |
| **Presentation & BI** | **Oracle APEX 26.x**, APEXlang (`.apx`) | Interactive renewable energy dashboard, KPI cards, JET charts, administrative log explorer with runtime log level switching (`logger.set_level`). |
| **Artificial Intelligence** | **Google Gemini API** (`google-genai` SDK - Planned) | Automated narrative executive reporting (*Automated Executive Insights*) and conversational analytics (Text-to-SQL). |
| **Code Quality & Testing** | `pytest`, `pytest-mock`, `ruff`, `apexctl` | Fast offline unit testing with mocks, live integration tests (Oracle ADW & Ember API), E2E pipeline tests, and APEXlang AST validation. |

---

## 📂 Repository Structure

```text
helios/
├── apex/                            # Oracle APEX frontend application
│   └── helios/                      # APEXlang (.apx) application source (App ID 100)
├── dags/                            # Apache Airflow DAGs (TaskFlow API)
│   └── helios_elt_dag.py            # Primary ELT DAG: Extraction -> Staging -> Core -> AI Insights
├── data/                            # Local data store
│   ├── raw/                         # 🥉 Bronze Lake: raw 1:1 JSON payload dumps
│   ├── watermarks/                  # Incremental temporal watermark registry
│   └── samples/                     # Offline API sample mock payloads
├── db/                              # Oracle SQL & PL/SQL database codebase (Version controlled)
│   ├── deploy.sql                   # Master deployment script
│   ├── 00_admin/                    # Schema administration (HELIOS_STG, CORE, APEX, LOGGER)
│   ├── 01_logger/                   # OraOpenSource Logger 3.1.1 installer and grants
│   ├── 02_stg/                      # Landing tables: STG_EMBER_*
│   ├── 03_core/                     # Star schema: DIM_*, FACT_*, PKG_EMBER_ELT*, SmartDB views
│   └── 04_apex/                     # Synonyms and SQL Macro package PKG_APEX_QUERIES
├── infrastructure/                  # Isolated local infrastructure stacks
│   └── oracle/                      # Local Oracle AI DB 26ai Free + ORDS/APEX Docker setup
├── src/helios/                      # Application Python package
│   ├── agent/                       # GenAI Executive Insights agent (Google Gemini API)
│   ├── client/                      # Ember Energy API HTTP client
│   ├── db/                          # DatabaseConnectorFactory & OracleDatabaseConnector (mTLS & TCP)
│   └── elt/                         # ELT pipeline modules: extraction (E), load (L), transform (T)
├── tests/                           # Test suite
│   ├── unit/                        # Fast unit tests with MagicMock
│   ├── integration/                 # Integration tests with live Oracle ADW and Ember API
│   └── e2e/                         # End-to-End pipeline execution tests
├── Dockerfile                       # Extended Airflow image with Helios dependencies
├── docker-compose.yml               # Multi-container Apache Airflow setup
└── pyproject.toml                   # Project dependencies and tool configurations
```

---

## ⚙️ Quickstart & Setup Guide

### 1. Prerequisites
* **Python 3.11+**
* **Docker Desktop** (for running Apache Airflow containers)
* An active **Oracle Database** instance (Oracle ADW Always Free on OCI recommended) with downloaded mTLS `wallet/`
* An **Ember Energy API Key** ([Free registration](https://ember-climate.org/data/api/))

### 2. Environment Configuration
Create a `.env` file in the project root:
```dotenv
# Ember Energy API
EMBER_API_KEY=your_ember_api_key_here

# Database Connection (Oracle ADW mTLS or local TCP)
DB_TYPE=ORACLE
ORACLE_DSN=your_db_low
ORACLE_WALLET_DIR=./wallet/wallet_ADW
ORACLE_WALLET_PASSWORD=your_wallet_password

# Optional: Connection Pool Tuning (defaults: 1 / 4 / 1)
ORACLE_POOL_MIN=1
ORACLE_POOL_MAX=4
ORACLE_POOL_INCREMENT=1

# Pipeline Schema Credentials
HELIOS_STAGING_USER=HELIOS_STG
HELIOS_STAGING_PASSWORD=your_stg_password
HELIOS_CORE_USER=HELIOS_CORE
HELIOS_CORE_PASSWORD=your_core_password

# Optional: Additional Accounts (admin, logger, apex)
ORACLE_ADMIN_USER=ADMIN
ORACLE_ADMIN_PASSWORD=your_admin_password

# Google Gemini API (AI Executive Insights)
GEMINI_API_KEY=your_gemini_api_key_here
GEMINI_MODEL=gemini-2.5-flash
```

### 3. Python Environment Setup
```bash
python -m venv venv

# Windows:
.\venv\Scripts\activate
# Linux/macOS:
source venv/bin/activate

# Install package in editable mode with development dependencies (pytest):
pip install -e ".[dev]"
```

### 4. Running Tests
```bash
# Unit tests (isolated offline testing with mocks):
pytest tests/unit

# Integration tests (live Oracle ADW and Ember API):
pytest tests/integration

# End-to-End pipeline tests:
pytest tests/e2e
```

### 5. Pipeline Orchestration with Airflow
```bash
docker compose up -d
```
Access the Apache Airflow web interface at: `http://localhost:8080` (default credentials: `airflow` / `airflow`).  
The primary DAG to trigger is: `helios_elt_pipeline`.

---

## 📌 Acknowledgments

* **[Ember Energy API](https://ember-climate.org/)** — for providing open, comprehensive electricity and emissions datasets via their REST API.
* **[OraOpenSource Logger](https://github.com/OraOpenSource/Logger)** — for the open-source PL/SQL logging and instrumentation utility used across the database layer.

---

## 📄 License

This project is licensed under the **MIT License**. See the [LICENSE](LICENSE) file for details.