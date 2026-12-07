import time

from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, generate_latest

from src.config import APP_ENV, APP_NAME, APP_VERSION
from src.logger import logger
from src.metrics import APP_INFO, HTTP_REQUEST_DURATION, HTTP_REQUESTS

app = FastAPI(
    title=APP_NAME,
    version=APP_VERSION,
)

APP_INFO.info(
    {
        "version": APP_VERSION,
        "environment": APP_ENV,
    }
)


@app.middleware("http")
async def observe_requests(request: Request, call_next):
    start_time = time.perf_counter()
    status_code = 500

    try:
        response = await call_next(request)
        status_code = response.status_code
        return response
    finally:
        duration = time.perf_counter() - start_time

        route = request.scope.get("route")
        endpoint = getattr(route, "path", "unmatched")

        if request.url.path != "/metrics":
            HTTP_REQUESTS.labels(
                method=request.method,
                endpoint=endpoint,
                status=str(status_code),
            ).inc()

            HTTP_REQUEST_DURATION.labels(
                method=request.method,
                endpoint=endpoint,
            ).observe(duration)

            logger.info(
                "HTTP request",
                extra={
                    "fields": {
                        "method": request.method,
                        "endpoint": endpoint,
                        "status_code": status_code,
                        "duration_ms": round(duration * 1000, 2),
                    }
                },
            )


@app.get("/")
def root():
    return {"message": APP_NAME}


@app.get("/health/live")
def liveness():
    return {"status": "alive"}


@app.get("/health/ready")
def readiness():
    return {"status": "ready"}


@app.get("/api/v1/info")
def application_info():
    return {
        "name": APP_NAME,
        "version": APP_VERSION,
        "environment": APP_ENV,
    }


@app.get("/metrics", include_in_schema=False)
def metrics():
    return Response(
        content=generate_latest(),
        media_type=CONTENT_TYPE_LATEST,
    )
