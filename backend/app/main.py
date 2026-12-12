import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.routes.predict import router as predict_router
from app.services.model_service import ModelNotReady, get_model_service

logger = logging.getLogger('uvicorn.error')


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Modeli açılışta bir kez yükle; ilk istek yavaş olmasın.
    # Model yoksa servis yine açılır, /predict anlaşılır bir 503 döndürür.
    try:
        get_model_service()
        logger.info('Model yüklendi.')
    except ModelNotReady as exc:
        logger.warning('Model yüklenemedi: %s', exc)
    yield


app = FastAPI(title='Environmental Sound Classification API', lifespan=lifespan)
app.include_router(predict_router)


@app.get('/health')
def health():
    return {'status': 'ok'}
