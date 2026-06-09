@echo off
setlocal

echo ============================================================
echo   ICU Deterioration Project — Local Startup (No Docker)
echo ============================================================
echo.
echo Services that will start:
echo   FastAPI    -^> http://localhost:8000
echo   MLflow     -^> http://localhost:5000
echo   Streamlit  -^> http://localhost:8501
echo   Airflow    -^> http://localhost:8080  (if installed)
echo.
echo NOTE: Prometheus and Grafana require Docker or manual
echo       binary installation. Skip them for local dev.
echo.
pause

:: ── 1. MLflow Tracking Server ────────────────────────────────────────────────
echo [1/4] Starting MLflow Tracking Server on port 5000...
start "MLflow Server" cmd /k "mlflow server --backend-store-uri sqlite:///mlflow.db --default-artifact-root ./mlruns --host 127.0.0.1 --port 5000"
echo Waiting for MLflow to start...
timeout /t 6 /nobreak >nul
echo.

:: ── 2. FastAPI Backend ────────────────────────────────────────────────────────
echo [2/4] Starting FastAPI Backend on port 8000...
set MLFLOW_TRACKING_URI=http://127.0.0.1:5000
start "FastAPI Server" cmd /k "set MLFLOW_TRACKING_URI=http://127.0.0.1:5000 && uvicorn api:app --host 127.0.0.1 --port 8000 --reload"
echo Waiting for FastAPI to start...
timeout /t 8 /nobreak >nul
echo.

:: ── 3. Streamlit Dashboard ────────────────────────────────────────────────────
echo [3/4] Starting Streamlit Dashboard on port 8501...
start "Streamlit Dashboard" cmd /k "set API_URL=http://127.0.0.1:8000 && set MLFLOW_TRACKING_URI=http://127.0.0.1:5000 && streamlit run streamlit_app.py --server.port=8501 --server.address=127.0.0.1"
echo Waiting for Streamlit to start...
timeout /t 5 /nobreak >nul
echo.

:: ── 4. Airflow (optional — only if installed) ─────────────────────────────────
echo [4/4] Checking if Airflow is installed...
airflow version >nul 2>&1
if %errorlevel% == 0 (
    echo Airflow found. Starting Airflow on port 8080...
    set AIRFLOW__CORE__EXECUTOR=SequentialExecutor
    set AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=sqlite:///airflow.db
    set AIRFLOW__CORE__LOAD_EXAMPLES=False
    set AIRFLOW__WEBSERVER__SECRET_KEY=icu-airflow-secret
    set MLFLOW_TRACKING_URI=http://127.0.0.1:5000
    start "Airflow Init" cmd /k "airflow db migrate && airflow users create --username admin --password admin --firstname ICU --lastname Admin --role Admin --email admin@icu.local"
    timeout /t 10 /nobreak >nul
    start "Airflow Webserver" cmd /k "set MLFLOW_TRACKING_URI=http://127.0.0.1:5000 && airflow webserver --port 8080"
    start "Airflow Scheduler" cmd /k "set MLFLOW_TRACKING_URI=http://127.0.0.1:5000 && airflow scheduler"
) else (
    echo Airflow not installed - skipping.
    echo To install: pip install apache-airflow
)
echo.

echo ============================================================
echo   All available services are now starting!
echo ============================================================
echo.
echo   FastAPI    -^> http://localhost:8000
echo   FastAPI docs -^> http://localhost:8000/docs
echo   MLflow     -^> http://localhost:5000
echo   Streamlit  -^> http://localhost:8501
echo   Airflow    -^> http://localhost:8080  (admin/admin)
echo.
echo   Prometheus and Grafana: use docker-compose on your VPS.
echo.
echo Close the opened windows to stop each service.
echo ============================================================
pause
