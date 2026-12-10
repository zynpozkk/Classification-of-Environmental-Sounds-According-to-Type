# Classification of Environmental Sounds According to Type

A full-stack project for classifying environmental sounds using a machine learning model, a FastAPI backend, and a Flutter mobile application.

## Structure

- `mobile/`: Flutter application
- `backend/`: FastAPI prediction service
- `ml/`: data preparation, training, and evaluation
- `docs/`: project documentation
- `scripts/`: automation and utility scripts

## Backend

```bash
cd backend
python -m pip install -r requirements.txt
uvicorn app.main:app --reload
```

## Mobile

```bash
cd mobile
flutter pub get
flutter run
```
