## Sample Application

The project includes a lightweight FastAPI application used to demonstrate containerization, deployment, monitoring, and CI/CD.

### Run locally

Requirements: Python 3.11 or later.

```powershell
cd app
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m uvicorn src.main:app --host 127.0.0.1 --port 8000
```

### API endpoints

| Endpoint | Description |
|---|---|
| `/` | Application overview |
| `/health/live` | Liveness check |
| `/health/ready` | Readiness check |
| `/api/v1/info` | Application information |
| `/metrics` | Prometheus metrics |
| `/docs` | Interactive API documentation |

### Configuration

The application supports the following environment variables:

| Variable | Default |
|---|---|
| `APP_NAME` | AWS DevOps Platform |
| `APP_VERSION` | 1.0.0 |
| `APP_ENV` | development |

Application request logs are written to stdout in JSON format.

### Testing

Run the following commands from the `app` directory with the virtual environment activated:

```powershell
python -m pip install -r requirements-dev.txt
python -m pytest -v
python -m ruff check src tests
python -m ruff format --check src tests
python -m pip check
```

All six application tests passed during local verification. One dependency deprecation warning remains in the test client.