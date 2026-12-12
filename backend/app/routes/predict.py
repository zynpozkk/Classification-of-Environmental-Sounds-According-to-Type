import time

from fastapi import APIRouter, File, HTTPException, UploadFile
from fastapi.concurrency import run_in_threadpool

from app.schemas.prediction import ErrorResponse, PredictionResponse
from app.services.audio_preprocessing import AudioError, preprocess_audio
from app.services.model_service import ModelNotReady, get_model_service

router = APIRouter(prefix='/predict', tags=['prediction'])


@router.post(
    '/',
    response_model=PredictionResponse,
    responses={400: {'model': ErrorResponse, 'description': 'Boş, bozuk, sessiz ya da desteklenmeyen dosya'},
               503: {'model': ErrorResponse, 'description': 'Model yüklenemedi'}},
)
async def predict(audio: UploadFile = File(..., description='Ses dosyası (wav önerilir)')):
    start = time.perf_counter()
    data = await audio.read()
    try:
        features = await run_in_threadpool(preprocess_audio, data, audio.filename or 'audio.wav')
        service = await run_in_threadpool(get_model_service)
        result = await run_in_threadpool(service.predict, features)
    except AudioError as exc:
        raise HTTPException(status_code=400, detail=str(exc))
    except ModelNotReady as exc:
        raise HTTPException(status_code=503, detail=f'Model hazır değil: {exc}')

    result['filename'] = audio.filename
    result['processing_ms'] = round((time.perf_counter() - start) * 1000, 1)
    return result
