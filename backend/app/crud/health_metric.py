from collections.abc import Sequence

from sqlalchemy import distinct, func, select
from sqlalchemy.orm import Session

from app.models.health_metric import HealthMetric
from app.schemas.health_metric import (
    AlertLevel,
    BmiAggregate,
    BloodPressureAggregate,
    HealthMetricAlert,
    HealthMetricCreate,
    HealthMetricUpdate,
    HeartRateAggregate,
    MetricType,
    MetricsAggregateSummary,
)


def get_metric(db: Session, metric_id: int) -> HealthMetric | None:
    return db.get(HealthMetric, metric_id)


def list_metrics(
    db: Session,
    user_id: int | None = None,
    profile_id: str | None = None,
    skip: int = 0,
    limit: int = 100,
) -> Sequence[HealthMetric]:
    query = select(HealthMetric).order_by(HealthMetric.recorded_at.desc(), HealthMetric.id.desc())
    if user_id is not None:
        query = query.where(HealthMetric.user_id == user_id)
    if profile_id is not None:
        query = query.where(HealthMetric.profile_id == profile_id)
    return db.scalars(query.offset(skip).limit(limit)).all()


def list_recent_metrics(
    db: Session,
    user_id: int,
    profile_id: str | None = None,
    limit: int = 10,
) -> Sequence[HealthMetric]:
    query = (
        select(HealthMetric)
        .where(HealthMetric.user_id == user_id)
        .order_by(HealthMetric.recorded_at.desc(), HealthMetric.id.desc())
        .limit(limit)
    )
    if profile_id is not None:
        query = query.where(HealthMetric.profile_id == profile_id)
    return db.scalars(query).all()


def create_metric(db: Session, metric_in: HealthMetricCreate) -> HealthMetric:
    metric = HealthMetric(**metric_in.model_dump())
    db.add(metric)
    db.commit()
    db.refresh(metric)
    return metric


def update_metric(db: Session, metric: HealthMetric, metric_in: HealthMetricUpdate) -> HealthMetric:
    update_data = metric_in.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(metric, field, value)
    db.add(metric)
    db.commit()
    db.refresh(metric)
    return metric


def delete_metric(db: Session, metric: HealthMetric) -> None:
    db.delete(metric)
    db.commit()


def aggregate_metrics(db: Session, user_id: int) -> MetricsAggregateSummary:
    base_filter = (HealthMetric.user_id == user_id,)
    total_records = db.scalar(select(func.count()).where(*base_filter)) or 0
    profiles_tracked = (
        db.scalar(select(func.count(distinct(HealthMetric.profile_id))).where(*base_filter))
        or 0
    )
    latest_recorded_at = db.scalar(select(func.max(HealthMetric.recorded_at)).where(*base_filter))

    return MetricsAggregateSummary(
        user_id=user_id,
        total_records=total_records,
        profiles_tracked=profiles_tracked,
        latest_recorded_at=latest_recorded_at,
        bmi=_aggregate_bmi(db, user_id),
        blood_pressure=_aggregate_blood_pressure(db, user_id),
        heart_rate=_aggregate_heart_rate(db, user_id),
    )


def generate_alerts(
    db: Session,
    user_id: int,
    profile_id: str | None = None,
    limit: int = 20,
) -> list[HealthMetricAlert]:
    query = (
        select(HealthMetric)
        .where(HealthMetric.user_id == user_id)
        .order_by(HealthMetric.recorded_at.desc(), HealthMetric.id.desc())
    )
    if profile_id is not None:
        query = query.where(HealthMetric.profile_id == profile_id)

    alerts: list[HealthMetricAlert] = []
    for metric in db.scalars(query):
        alert = _build_alert(metric)
        if alert:
            alerts.append(alert)
        if len(alerts) >= limit:
            break
    return alerts


def _aggregate_bmi(db: Session, user_id: int) -> BmiAggregate | None:
    result = db.execute(
        select(
            func.count(HealthMetric.id),
            func.min(HealthMetric.recorded_at),
            func.max(HealthMetric.recorded_at),
            func.avg(HealthMetric.bmi),
            func.min(HealthMetric.bmi),
            func.max(HealthMetric.bmi),
            func.avg(HealthMetric.weight_kg),
            func.avg(HealthMetric.height_cm),
        ).where(
            HealthMetric.user_id == user_id,
            HealthMetric.metric_type == MetricType.bmi.value,
        )
    ).one()

    count = result[0] or 0
    if count == 0:
        return None

    return BmiAggregate(
        count=count,
        first_recorded_at=result[1],
        last_recorded_at=result[2],
        average_bmi=result[3],
        min_bmi=result[4],
        max_bmi=result[5],
        average_weight_kg=result[6],
        average_height_cm=result[7],
    )


def _aggregate_blood_pressure(db: Session, user_id: int) -> BloodPressureAggregate | None:
    result = db.execute(
        select(
            func.count(HealthMetric.id),
            func.min(HealthMetric.recorded_at),
            func.max(HealthMetric.recorded_at),
            func.avg(HealthMetric.systolic),
            func.avg(HealthMetric.diastolic),
            func.max(HealthMetric.systolic),
            func.max(HealthMetric.diastolic),
            func.min(HealthMetric.systolic),
            func.min(HealthMetric.diastolic),
        ).where(
            HealthMetric.user_id == user_id,
            HealthMetric.metric_type == MetricType.blood_pressure.value,
        )
    ).one()

    count = result[0] or 0
    if count == 0:
        return None

    return BloodPressureAggregate(
        count=count,
        first_recorded_at=result[1],
        last_recorded_at=result[2],
        average_systolic=result[3],
        average_diastolic=result[4],
        max_systolic=result[5],
        max_diastolic=result[6],
        min_systolic=result[7],
        min_diastolic=result[8],
    )


def _aggregate_heart_rate(db: Session, user_id: int) -> HeartRateAggregate | None:
    result = db.execute(
        select(
            func.count(HealthMetric.id),
            func.min(HealthMetric.recorded_at),
            func.max(HealthMetric.recorded_at),
            func.avg(HealthMetric.heart_rate),
            func.max(HealthMetric.heart_rate),
            func.min(HealthMetric.heart_rate),
        ).where(
            HealthMetric.user_id == user_id,
            HealthMetric.metric_type == MetricType.heart_rate.value,
        )
    ).one()

    count = result[0] or 0
    if count == 0:
        return None

    return HeartRateAggregate(
        count=count,
        first_recorded_at=result[1],
        last_recorded_at=result[2],
        average_heart_rate=result[3],
        max_heart_rate=result[4],
        min_heart_rate=result[5],
    )


def _build_alert(metric: HealthMetric) -> HealthMetricAlert | None:
    metric_type = MetricType(metric.metric_type)
    if metric_type == MetricType.bmi:
        return _alert_for_bmi(metric)
    if metric_type == MetricType.blood_pressure:
        return _alert_for_blood_pressure(metric)
    if metric_type == MetricType.heart_rate:
        return _alert_for_heart_rate(metric)
    return None


def _alert_for_bmi(metric: HealthMetric) -> HealthMetricAlert | None:
    bmi = metric.bmi
    if bmi is None:
        return None

    if bmi < 16:
        level = AlertLevel.danger
        message = f"BMI quá thấp: {bmi:.1f}"
        recommendation = "Cần gặp bác sĩ ngay. Có nguy cơ suy dinh dưỡng nghiêm trọng."
    elif bmi < 18.5:
        level = AlertLevel.warning
        message = f"BMI thấp: {bmi:.1f}"
        recommendation = "Cần tăng cường dinh dưỡng. Tham khảo chế độ ăn với chuyên gia."
    elif bmi >= 30:
        level = AlertLevel.danger
        message = f"BMI quá cao: {bmi:.1f}"
        recommendation = "Nguy cơ béo phì. Cần giảm cân và tập thể dục đều đặn."
    elif bmi >= 25:
        level = AlertLevel.warning
        message = f"BMI hơi cao: {bmi:.1f}"
        recommendation = "Cần kiểm soát cân nặng. Tăng cường vận động."
    else:
        return None

    return HealthMetricAlert(
        id=str(metric.id),
        profile_id=metric.profile_id,
        profile_name=metric.profile_name,
        metric_type=MetricType.bmi,
        level=level,
        message=message,
        recommendation=recommendation,
        recorded_at=metric.recorded_at,
        value=bmi,
    )


def _alert_for_blood_pressure(metric: HealthMetric) -> HealthMetricAlert | None:
    systolic = metric.systolic
    diastolic = metric.diastolic
    if systolic is None or diastolic is None:
        return None

    if systolic >= 180 or diastolic >= 120:
        level = AlertLevel.danger
        message = f"Huyết áp rất cao: {systolic}/{diastolic} mmHg"
        recommendation = "CẤP CỨU! Cần đến bệnh viện ngay lập tức."
    elif systolic >= 140 or diastolic >= 90:
        level = AlertLevel.warning
        message = f"Huyết áp cao: {systolic}/{diastolic} mmHg"
        recommendation = "Cần theo dõi và gặp bác sĩ. Giảm muối trong ăn uống."
    elif systolic < 90 or diastolic < 60:
        level = AlertLevel.warning
        message = f"Huyết áp thấp: {systolic}/{diastolic} mmHg"
        recommendation = "Cần theo dõi. Uống đủ nước và tránh đứng dậy đột ngột."
    else:
        return None

    return HealthMetricAlert(
        id=str(metric.id),
        profile_id=metric.profile_id,
        profile_name=metric.profile_name,
        metric_type=MetricType.blood_pressure,
        level=level,
        message=message,
        recommendation=recommendation,
        recorded_at=metric.recorded_at,
        systolic=systolic,
        diastolic=diastolic,
    )


def _alert_for_heart_rate(metric: HealthMetric) -> HealthMetricAlert | None:
    heart_rate = metric.heart_rate
    if heart_rate is None:
        return None

    if heart_rate < 50:
        level = AlertLevel.danger
        message = f"Nhịp tim rất chậm: {heart_rate} bpm"
        recommendation = "Cần gặp bác sĩ ngay. Có thể là rối loạn nhịp tim."
    elif heart_rate < 60:
        level = AlertLevel.warning
        message = f"Nhịp tim chậm: {heart_rate} bpm"
        recommendation = "Theo dõi thêm và đảm bảo nghỉ ngơi đầy đủ."
    elif heart_rate > 120:
        level = AlertLevel.danger
        message = f"Nhịp tim rất cao: {heart_rate} bpm"
        recommendation = "Có thể bị rối loạn nhịp. Cần được thăm khám khẩn cấp."
    elif heart_rate > 100:
        level = AlertLevel.warning
        message = f"Nhịp tim cao: {heart_rate} bpm"
        recommendation = "Kiểm tra lại sau khi nghỉ ngơi. Uống đủ nước."
    else:
        return None

    return HealthMetricAlert(
        id=str(metric.id),
        profile_id=metric.profile_id,
        profile_name=metric.profile_name,
        metric_type=MetricType.heart_rate,
        level=level,
        message=message,
        recommendation=recommendation,
        recorded_at=metric.recorded_at,
        heart_rate=heart_rate,
        value=float(heart_rate),
    )
