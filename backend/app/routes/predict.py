from fastapi import APIRouter, UploadFile, File

router = APIRouter(prefix='/predict', tags=['prediction'])

@router.post('/')
async def predict(audio: UploadFile = File(...)):
    return {'label': 'unknown', 'confidence': 0.0, 'filename': audio.filename}
