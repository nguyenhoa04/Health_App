from datetime import datetime
from enum import Enum

from pydantic import BaseModel


class MetricType(str, Enum):
    bmi = "bmi"
    blood_pressure = "blood_pressure"
    heart_rate = "heart_rate"


class AlertLevel(str, Enum):
    danger = "danger"
    warning = "warning"
    normal = "normal"


class HealthMetricBase(BaseModel):
    profile_id: str
    profile_name: str
    metric_type: MetricType
    recorded_at: datetime
    height_cm: float | None = None
    weight_kg: float | None = None
    bmi: float | None = None
    systolic: int | None = None
    diastolic: int | None = None
    heart_rate: int | None = None
    session_id: str | None = None
    notes: str | None = None


class HealthMetricCreate(HealthMetricBase):
    user_id: int


class HealthMetricUpdate(BaseModel):
    profile_id: str | None = None
    profile_name: str | None = None
    metric_type: MetricType | None = None
    recorded_at: datetime | None = None
    height_cm: float | None = None
    weight_kg: float | None = None
    bmi: float | None = None
    systolic: int | None = None
    diastolic: int | None = None
    heart_rate: int | None = None
    session_id: str | None = None
    notes: str | None = None


class HealthMetricRead(HealthMetricBase):
    id: int
    user_id: int

    class Config:
        from_attributes = True


class MetricAggregateBase(BaseModel):
    count: int
    first_recorded_at: datetime | None = None
    last_recorded_at: datetime | None = None


class BmiAggregate(MetricAggregateBase):
    average_bmi: float | None = None
    min_bmi: float | None = None
    max_bmi: float | None = None
    average_weight_kg: float | None = None
    average_height_cm: float | None = None


class BloodPressureAggregate(MetricAggregateBase):
    average_systolic: float | None = None
    average_diastolic: float | None = None
    max_systolic: int | None = None
    max_diastolic: int | None = None
    min_systolic: int | None = None
    min_diastolic: int | None = None


class HeartRateAggregate(MetricAggregateBase):
    average_heart_rate: float | None = None
    max_heart_rate: int | None = None
    min_heart_rate: int | None = None


class MetricsAggregateSummary(BaseModel):
    user_id: int
    total_records: int
    profiles_tracked: int
    latest_recorded_at: datetime | None = None
    bmi: BmiAggregate | None = None
    blood_pressure: BloodPressureAggregate | None = None
    heart_rate: HeartRateAggregate | None = None


class HealthMetricAlert(BaseModel):
    id: str
    profile_id: str
    profile_name: str
    metric_type: MetricType
    level: AlertLevel
    message: str
    recommendation: str
    recorded_at: datetime
    value: float | None = None
    systolic: int | None = None
    diastolic: int | None = None
    heart_rate: int | None = None
