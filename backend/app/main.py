from fastapi import FastAPI

from app.routes.predict import router as predict_router

app = FastAPI(title='Environmental Sound Classification API')
app.include_router(predict_router)

@app.get('/health')
def health():
    return {'status': 'ok'}
