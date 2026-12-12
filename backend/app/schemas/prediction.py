from typing import Dict, Optional

from pydantic import BaseModel, Field


class PredictionResponse(BaseModel):
    label: str = Field(..., description="Tahmin edilen sınıf ('trafik', 'siren', ... ya da 'belirsiz')")
    confidence: float = Field(..., description='En yüksek sınıf olasılığı (0-1)')
    label_tr: str = Field(..., description='Ekranda gösterilecek Türkçe ad')
    is_uncertain: bool = Field(..., description='Güven 0.5 altındaysa true; label "belirsiz" olur')
    alert: bool = Field(..., description='Siren ya da cam kırılması uyarısı verilmeli mi')
    alert_type: Optional[str] = Field(None, description="'siren', 'cam_kirilmasi' ya da null")
    probabilities: Dict[str, float] = Field(..., description='Her sınıfın olasılığı')
    filename: Optional[str] = None
    processing_ms: float = Field(..., description='Sunucudaki işlem süresi (ms)')


class ErrorResponse(BaseModel):
    detail: str
