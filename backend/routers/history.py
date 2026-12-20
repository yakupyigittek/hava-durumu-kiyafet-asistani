"""
backend/routers/history.py
───────────────────────────
Kullanıcının Firestore'daki kombin geçmişi işlemleri.
(Firebase Admin SDK ile sunucu tarafından yönetilir)

Endpoints:
  GET  /api/v1/history/{user_id}        → Son 20 kayıt
  POST /api/v1/history/{user_id}        → Yeni kayıt ekle
  DELETE /api/v1/history/{user_id}/{id} → Kayıt sil
"""

from fastapi import APIRouter, HTTPException, Path, Body
from pydantic import BaseModel
from typing import Optional
from datetime import datetime
import logging

router = APIRouter(prefix="/api/v1/history", tags=["Kombin Geçmişi"])
logger = logging.getLogger(__name__)


class HistoryEntry(BaseModel):
    """Firestore'a yazılacak kombin kaydı"""
    user_id: str
    label: str
    label_tr: str
    confidence: float
    image_url: str            # Firebase Storage URL
    temperature: Optional[float] = None
    weather_condition: Optional[str] = None
    is_suitable: Optional[bool] = None
    note: Optional[str] = None
    created_at: str = datetime.utcnow().isoformat()


class HistoryResponse(BaseModel):
    success: bool
    document_id: str
    message: str


@router.get("/{user_id}", summary="Kombin Geçmişini Getir")
async def get_history(
    user_id: str = Path(..., description="Firebase UID"),
    limit: int = 20,
):
    """
    Kullanıcının son N kombin kaydını Firestore'dan getirir.
    Firebase Admin SDK entegrasyonu yapıldıktan sonra aktif olacak.
    """
    # TODO: Firebase Admin SDK entegrasyonu
    # from firebase_admin import firestore
    # db = firestore.client()
    # docs = db.collection("history").where("user_id", "==", user_id)
    #             .order_by("created_at", direction=firestore.Query.DESCENDING)
    #             .limit(limit).stream()
    # return [doc.to_dict() | {"id": doc.id} for doc in docs]

    return {
        "user_id": user_id,
        "entries": [],
        "message": "Firebase Admin SDK entegrasyonu bekleniyor."
    }


@router.post("/{user_id}", response_model=HistoryResponse, summary="Kombin Kaydı Ekle")
async def add_history(
    user_id: str = Path(..., description="Firebase UID"),
    entry: HistoryEntry = Body(...),
):
    """
    Yeni bir kombin kaydını Firestore'a yazar.
    """
    # TODO: Firebase Admin SDK entegrasyonu
    # from firebase_admin import firestore
    # db = firestore.client()
    # doc_ref = db.collection("history").add(entry.model_dump())
    # return HistoryResponse(success=True, document_id=doc_ref[1].id, message="Kaydedildi.")

    return HistoryResponse(
        success=True,
        document_id="placeholder-id",
        message="Firebase Admin SDK entegrasyonu bekleniyor."
    )


@router.delete("/{user_id}/{doc_id}", summary="Kombin Kaydını Sil")
async def delete_history(
    user_id: str = Path(...),
    doc_id: str = Path(...),
):
    # TODO: Firebase Admin SDK
    return {"success": True, "message": f"'{doc_id}' kaydı silindi (placeholder)."}
