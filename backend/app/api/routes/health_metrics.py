from datetime import date, datetime, timezone
import uuid
from typing import Any

from fastapi import APIRouter, Body, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field, ValidationError
from sqlalchemy.orm import Session

from app.crud import health_metric as health_metric_crud
from app.crud import measurement_session as session_crud
from app.crud import user as user_crud
from app.db.session import get_db
from app.models.health_metric import HealthMetric
from app.schemas.health_metric import (
    HealthMetricAlert,
    HealthMetricCreate,
    HealthMetricRead,
    HealthMetricUpdate,
    MetricType,
    MetricsAggregateSummary,
)
from app.schemas.measurement_session import (
    MeasurementSessionCreate,
    MeasurementSessionRead,
    MeasurementSessionStatus,
    compute_expiry,
)
from app.services.notification_manager import notification_manager

router = APIRouter()
_METRIC_TYPE_ALIASES: dict[str, MetricType] = {
    "heart_rate": MetricType.heart_rate,
    "heart-rate": MetricType.heart_rate,
    "heartrate": MetricType.heart_rate,
    "heart rate": MetricType.heart_rate,
    "hr": MetricType.heart_rate,
    "bpm": MetricType.heart_rate,
    "pulse": MetricType.heart_rate,
    "blood_pressure": MetricType.blood_pressure,
    "blood-pressure": MetricType.blood_pressure,
    "bloodpressure": MetricType.blood_pressure,
    "blood pressure": MetricType.blood_pressure,
    "bp": MetricType.blood_pressure,
    "bmi": MetricType.bmi,
    "body_mass_index": MetricType.bmi,
    "body-mass-index": MetricType.bmi,
    "body mass index": MetricType.bmi,
}


class SessionHeartRatePayload(BaseModel):
    heart_rate: int | None = Field(default=None, description="Heart rate in bpm")
    metric_value: int | None = Field(default=None, description="Alias for heart_rate, accepts bpm")
    recorded_at: datetime | None = Field(default=None, description="ISO datetime, defaults to now")


async def _emit_metric_event(event: str, metric: HealthMetricRead) -> None:
    payload: dict[str, Any] = {
        "metric": metric.model_dump(),
    }
    message = _build_metric_notification_message(event, metric)
    if message:
        payload["message"] = message
    await notification_manager.push_event(metric.user_id, event, payload)


def _build_metric_notification_message(event: str, metric: HealthMetricRead) -> str | None:
    readable_metric = metric.metric_type.value.replace("_", " ")
    profile_name = metric.profile_name
    if event == "metrics.created":
        return f"{profile_name} logged a new {readable_metric} measurement."
    if event == "metrics.updated":
        return f"{profile_name}'s {readable_metric} record was updated."
    if event == "metrics.deleted":
        return f"{profile_name}'s {readable_metric} record was removed."
    return None


@router.get("", response_model=list[HealthMetricRead])
def read_metrics(
    user_id: int | None = Query(default=None, description="Filter by user id"),
    profile_id: str | None = Query(default=None, description="Filter by profile id"),
    skip: int = 0,
    limit: int = 100,
    db: Session = Depends(get_db),
):
    return health_metric_crud.list_metrics(
        db,
        user_id=user_id,
        profile_id=profile_id,
        skip=skip,
        limit=limit,
    )


@router.post(
    "/measurement-sessions",
    response_model=MeasurementSessionRead,
    status_code=status.HTTP_201_CREATED,
)
def create_measurement_session(
    payload: MeasurementSessionCreate = Body(...),
    db: Session = Depends(get_db),
):
    if not user_crud.get_user(db, payload.user_id):
        raise HTTPException(status_code=404, detail="User not found")
    expires_at = compute_expiry(payload.duration_seconds)
    session_id = uuid.uuid4().hex
    session = session_crud.create_session(db, payload, session_id=session_id, expires_at=expires_at)
    return MeasurementSessionRead.model_validate(session)


@router.get(
    "/devices/{device_id}/active-session",
    response_model=MeasurementSessionRead,
)
def get_active_session_for_device(device_id: str, db: Session = Depends(get_db)):
    session = session_crud.get_active_for_device(db, device_id)
    if not session:
        raise HTTPException(status_code=404, detail="No active session")
    return MeasurementSessionRead.model_validate(session)


@router.post(
    "/measurement-sessions/{session_id}/stop",
    response_model=MeasurementSessionRead,
)
def stop_measurement_session(session_id: str, db: Session = Depends(get_db)):
    session = session_crud.get_session(db, session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found or expired")
    if session.status != MeasurementSessionStatus.active.value:
        raise HTTPException(status_code=400, detail="Session is not active")
    updated = session_crud.stop_session(db, session, MeasurementSessionStatus.completed)
    return MeasurementSessionRead.model_validate(updated)


@router.post(
    "/measurement-sessions/{session_id}/metrics",
    response_model=HealthMetricRead,
    status_code=status.HTTP_201_CREATED,
)
async def create_metric_for_session(
    session_id: str,
    payload: SessionHeartRatePayload = Body(...),
    db: Session = Depends(get_db),
):
    session = session_crud.get_session(db, session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found or expired")

    heart_rate = payload.heart_rate if payload.heart_rate is not None else payload.metric_value
    if heart_rate is None:
        raise HTTPException(status_code=400, detail="heart_rate is required")

    recorded_at = payload.recorded_at or datetime.now(timezone.utc)
    metric_in = HealthMetricCreate(
        user_id=session.user_id,
        profile_id=session.profile_id,
        profile_name=session.profile_name,
        metric_type=MetricType.heart_rate,
        recorded_at=recorded_at,
        heart_rate=heart_rate,
        session_id=session.id,
    )
    created_metric = health_metric_crud.create_metric(db, metric_in)
    metric_read = HealthMetricRead.model_validate(created_metric)
    await _emit_metric_event("metrics.created", metric_read)
    return metric_read


@router.post("", response_model=HealthMetricRead, status_code=status.HTTP_201_CREATED)
async def create_metric(metric_payload: dict[str, Any] = Body(...), db: Session = Depends(get_db)):
    metric_in = _parse_metric_payload(metric_payload)

    session_override = None
    if metric_in.session_id:
        session_override = session_crud.get_session(db, metric_in.session_id)
        if not session_override:
            raise HTTPException(status_code=404, detail="Session not found or expired")
        if session_override.status != MeasurementSessionStatus.active.value:
            raise HTTPException(status_code=400, detail="Session is not active")

    if session_override:
        metric_in.user_id = session_override.user_id
        metric_in.profile_id = session_override.profile_id
        metric_in.profile_name = session_override.profile_name

    if not user_crud.get_user(db, metric_in.user_id):
        raise HTTPException(status_code=404, detail="User not found")
    _validate_metric_payload(metric_in.metric_type, metric_in.model_dump())
    created_metric = health_metric_crud.create_metric(db, metric_in)
    metric_read = HealthMetricRead.model_validate(created_metric)
    await _emit_metric_event("metrics.created", metric_read)
    return metric_read


@router.get("/recent", response_model=list[HealthMetricRead])
def read_recent_metrics(
    user_id: int = Query(..., description="Filter by user id"),
    profile_id: str | None = Query(default=None, description="Filter by profile id"),
    limit: int = Query(default=10, ge=1, le=100),
    db: Session = Depends(get_db),
):
    if not user_crud.get_user(db, user_id):
        raise HTTPException(status_code=404, detail="User not found")
    return health_metric_crud.list_recent_metrics(
        db,
        user_id=user_id,
        profile_id=profile_id,
        limit=limit,
    )


@router.get("/aggregates", response_model=MetricsAggregateSummary)
def read_metric_aggregates(
    user_id: int = Query(..., description="Filter by user id"),
    db: Session = Depends(get_db),
):
    if not user_crud.get_user(db, user_id):
        raise HTTPException(status_code=404, detail="User not found")
    return health_metric_crud.aggregate_metrics(db, user_id=user_id)


@router.get("/alerts", response_model=list[HealthMetricAlert])
def read_metric_alerts(
    user_id: int = Query(..., description="Filter by user id"),
    profile_id: str | None = Query(default=None, description="Filter by profile id"),
    limit: int = Query(default=20, ge=1, le=100),
    db: Session = Depends(get_db),
):
    if not user_crud.get_user(db, user_id):
        raise HTTPException(status_code=404, detail="User not found")
    return health_metric_crud.generate_alerts(
        db,
        user_id=user_id,
        profile_id=profile_id,
        limit=limit,
    )


@router.put("/{metric_id}", response_model=HealthMetricRead)
async def update_metric(metric_id: int, metric_in: HealthMetricUpdate, db: Session = Depends(get_db)):
    db_metric = health_metric_crud.get_metric(db, metric_id)
    if not db_metric:
        raise HTTPException(status_code=404, detail="Metric not found")

    effective_type = (
        metric_in.metric_type
        if metric_in.metric_type is not None
        else MetricType(db_metric.metric_type)
    )
    merged_payload = _merge_metric_payload(db_metric, metric_in)
    _validate_metric_payload(effective_type, merged_payload)

    updated_metric = health_metric_crud.update_metric(db, db_metric, metric_in)
    metric_read = HealthMetricRead.model_validate(updated_metric)
    await _emit_metric_event("metrics.updated", metric_read)
    return metric_read


@router.delete("/{metric_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_metric(metric_id: int, db: Session = Depends(get_db)):
    db_metric = health_metric_crud.get_metric(db, metric_id)
    if not db_metric:
        raise HTTPException(status_code=404, detail="Metric not found")
    metric_read = HealthMetricRead.model_validate(db_metric)
    health_metric_crud.delete_metric(db, db_metric)
    await _emit_metric_event("metrics.deleted", metric_read)
    return None


def _merge_metric_payload(metric: HealthMetric, payload: HealthMetricUpdate) -> dict:
    data = {
        "profile_id": metric.profile_id,
        "profile_name": metric.profile_name or "",
        "height_cm": metric.height_cm,
        "weight_kg": metric.weight_kg,
        "bmi": metric.bmi,
        "systolic": metric.systolic,
        "diastolic": metric.diastolic,
        "heart_rate": metric.heart_rate,
        "notes": metric.notes,
    }
    for key, value in payload.model_dump(exclude_unset=True).items():
        data[key] = value
    return data


def _validate_metric_payload(metric_type: MetricType, payload: dict) -> None:
    profile_id = payload.get("profile_id") or ""
    profile_name = payload.get("profile_name") or ""
    if not profile_id.strip() or not profile_name.strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="profile_id and profile_name are required",
        )

    match metric_type:
        case MetricType.bmi:
            if not _has_values(payload, ["height_cm", "weight_kg", "bmi"]):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="BMI metrics require height_cm, weight_kg, and bmi values",
                )
        case MetricType.blood_pressure:
            if not _has_values(payload, ["systolic", "diastolic"]):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Blood pressure metrics require systolic and diastolic values",
                )
        case MetricType.heart_rate:
            if not _has_values(payload, ["heart_rate"]):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Heart rate metrics require heart_rate value",
                    )


def _has_values(payload: dict, keys: list[str]) -> bool:
    """Check whether required keys are present (None is treated as missing)."""
    for key in keys:
        if payload.get(key) is None:
            return False
    return True


def _parse_metric_payload(payload: dict[str, Any]) -> HealthMetricCreate:
    try:
        return HealthMetricCreate(**payload)
    except ValidationError as original_error:
        if not _looks_like_simplified_payload(payload):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=original_error.errors(),
            ) from None
        normalized = _coerce_simplified_metric_payload(payload)
        try:
            return HealthMetricCreate(**normalized)
        except ValidationError as final_error:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=final_error.errors(),
            ) from None


def _looks_like_simplified_payload(payload: dict[str, Any]) -> bool:
    lowered_keys = {key.lower() for key in payload}
    if {"metric_value", "recorded_on", "recordedon", "metricvalue"} & lowered_keys:
        return True
    if "profile_id" not in lowered_keys or "profile_name" not in lowered_keys:
        return True
    raw_type = _first_present(payload, "metric_type", "metricType")
    if isinstance(raw_type, str):
        normalized = _normalize_metric_type_key(raw_type)
        if normalized in _METRIC_TYPE_ALIASES:
            return True
    return False


def _coerce_simplified_metric_payload(payload: dict[str, Any]) -> dict[str, Any]:
    user_id_raw = _first_present(payload, "user_id", "userId")
    if user_id_raw is None:
        raise HTTPException(status_code=422, detail="user_id is required")
    try:
        user_id = int(user_id_raw)
    except (TypeError, ValueError):
        raise HTTPException(status_code=422, detail="user_id must be an integer") from None

    metric_type = _resolve_metric_type(_first_present(payload, "metric_type", "metricType"))
    recorded_at = _coerce_recorded_at(
        _first_present(payload, "recorded_at", "recordedAt", "recorded_on", "recordedOn")
    )

    data: dict[str, Any] = {
        "user_id": user_id,
        "profile_id": _coerce_profile_id(
            _first_present(payload, "profile_id", "profileId"),
            user_id=user_id,
        ),
        "profile_name": _coerce_profile_name(_first_present(payload, "profile_name", "profileName")),
        "metric_type": metric_type,
        "recorded_at": recorded_at,
        "height_cm": _first_present(payload, "height_cm", "heightCm"),
        "weight_kg": _first_present(payload, "weight_kg", "weightKg", "weight"),
        "bmi": payload.get("bmi"),
        "systolic": _first_present(payload, "systolic", "systolicValue"),
        "diastolic": _first_present(payload, "diastolic", "diastolicValue"),
        "heart_rate": _first_present(payload, "heart_rate", "heartRate"),
        "session_id": _first_present(payload, "session_id", "sessionId"),
        "notes": payload.get("notes"),
    }

    _apply_metric_value_from_payload(data, metric_type, payload)
    return data


def _apply_metric_value_from_payload(data: dict[str, Any], metric_type: MetricType, payload: dict[str, Any]) -> None:
    raw_value = _first_present(
        payload,
        "metric_value",
        "metricValue",
        "value",
        "value_raw",
        "valueRaw",
    )
    if raw_value is None:
        return

    if metric_type == MetricType.heart_rate:
        data["heart_rate"] = _coerce_int(raw_value, "metric_value")
    elif metric_type == MetricType.bmi:
        data["bmi"] = _coerce_float(raw_value, "metric_value")
    elif metric_type == MetricType.blood_pressure:
        systolic, diastolic = _parse_blood_pressure_value(raw_value)
        if systolic is None or diastolic is None:
            raise HTTPException(
                status_code=422,
                detail="Blood pressure metrics require systolic and diastolic values",
            )
        data["systolic"] = systolic
        data["diastolic"] = diastolic


def _parse_blood_pressure_value(raw_value: Any) -> tuple[int | None, int | None]:
    if isinstance(raw_value, str) and "/" in raw_value:
        systolic_str, diastolic_str = raw_value.split("/", 1)
        return _coerce_int(systolic_str, "metric_value"), _coerce_int(diastolic_str, "metric_value")
    if isinstance(raw_value, (tuple, list)) and len(raw_value) == 2:
        return _coerce_int(raw_value[0], "metric_value"), _coerce_int(raw_value[1], "metric_value")
    if isinstance(raw_value, dict):
        systolic = _first_present(raw_value, "systolic", "sys")
        diastolic = _first_present(raw_value, "diastolic", "dia")
        if systolic is None or diastolic is None:
            return None, None
        return _coerce_int(systolic, "metric_value"), _coerce_int(diastolic, "metric_value")
    return None, None


def _coerce_recorded_at(raw_value: Any | None) -> datetime:
    if raw_value is None:
        return datetime.now(timezone.utc)
    if isinstance(raw_value, datetime):
        return raw_value if raw_value.tzinfo else raw_value.replace(tzinfo=timezone.utc)
    if isinstance(raw_value, date):
        return datetime(raw_value.year, raw_value.month, raw_value.day, tzinfo=timezone.utc)
    if isinstance(raw_value, str):
        text = raw_value.strip()
        if not text:
            return datetime.now(timezone.utc)
        if text.endswith("Z"):
            text = text[:-1] + "+00:00"
        try:
            parsed = datetime.fromisoformat(text)
        except ValueError:
            raise HTTPException(
                status_code=422,
                detail=f"Invalid datetime format: {raw_value}",
            ) from None
        return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)
    raise HTTPException(status_code=422, detail="recorded_at must be a datetime or ISO string")


def _resolve_metric_type(raw_value: Any | None) -> MetricType:
    if raw_value is None:
        raise HTTPException(status_code=422, detail="metric_type is required")
    if isinstance(raw_value, MetricType):
        return raw_value
    if not isinstance(raw_value, str):
        raise HTTPException(status_code=422, detail="metric_type must be a string")
    normalized = _normalize_metric_type_key(raw_value)
    if normalized in _METRIC_TYPE_ALIASES:
        return _METRIC_TYPE_ALIASES[normalized]
    raise HTTPException(
        status_code=422,
        detail="metric_type must be one of: bmi, blood_pressure, heart_rate (aliases: hr, bp, bpm)",
    )


def _normalize_metric_type_key(raw_value: str) -> str:
    return raw_value.strip().lower().replace("-", "_").replace(" ", "_")


def _coerce_profile_id(raw_value: Any | None, *, user_id: int) -> str:
    if isinstance(raw_value, str):
        stripped = raw_value.strip()
        if stripped:
            return stripped
    elif raw_value is not None:
        raw_str = str(raw_value).strip()
        if raw_str:
            return raw_str
    return f"default-profile-{user_id}"


def _coerce_profile_name(raw_value: Any | None) -> str:
    if isinstance(raw_value, str):
        stripped = raw_value.strip()
        if stripped:
            return stripped
    elif raw_value is not None:
        raw_str = str(raw_value).strip()
        if raw_str:
            return raw_str
    return "Primary Profile"


def _first_present(payload: dict[str, Any], *keys: str) -> Any | None:
    for key in keys:
        if key in payload:
            return payload[key]
    return None


def _coerce_int(value: Any, field_name: str) -> int:
    try:
        if isinstance(value, int):
            return value
        if isinstance(value, float):
            return int(round(value))
        cleaned = str(value).strip()
        if not cleaned:
            raise ValueError
        return int(float(cleaned))
    except (TypeError, ValueError):
        raise HTTPException(
            status_code=422,
            detail=f"{field_name} must be a numeric value",
        ) from None


def _coerce_float(value: Any, field_name: str) -> float:
    try:
        if isinstance(value, (int, float)):
            return float(value)
        cleaned = str(value).strip()
        if not cleaned:
            raise ValueError
        return float(cleaned)
    except (TypeError, ValueError):
        raise HTTPException(
            status_code=422,
            detail=f"{field_name} must be a numeric value",
        ) from None
