from __future__ import annotations

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.session import get_db_session
from app.dependencies.auth import get_current_user
from app.models.friendship import Friendship
from app.models.task import Task, TaskStatus
from app.models.user import User
from app.schemas.challenge import ChallengeResponse

router = APIRouter()


def _normalize_dt(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt


def _calculate_streak_days(tasks: list[Task]) -> int:
    completed_dates = set()

    for task in tasks:
        if task.status != TaskStatus.done:
            continue

        completed_at = _normalize_dt(task.completed_at)
        if completed_at is None:
            completed_at = _normalize_dt(getattr(task, 'updated_at', None))

        if completed_at is None:
            continue

        completed_dates.add(completed_at.date())

    if not completed_dates:
        return 0

    today = datetime.now(timezone.utc).date()
    streak = 0
    current_day = today

    while current_day in completed_dates:
        streak += 1
        current_day -= timedelta(days=1)

    return streak


def _weekly_completed_tasks(tasks: list[Task]) -> int:
    now = datetime.now(timezone.utc)
    week_start = now - timedelta(days=now.weekday())
    week_start = week_start.replace(hour=0, minute=0, second=0, microsecond=0)

    count = 0

    for task in tasks:
        if task.status != TaskStatus.done:
            continue

        completed_at = _normalize_dt(task.completed_at)
        if completed_at is None:
            completed_at = _normalize_dt(getattr(task, 'updated_at', None))

        if completed_at is None:
            continue

        if completed_at >= week_start:
            count += 1

    return count


async def _get_network_users(
    current_user: User,
    db: AsyncSession,
) -> list[User]:
    friendship_rows = list(
        await db.scalars(
            select(Friendship).where(Friendship.user_id == current_user.id)
        )
    )

    friend_ids = [row.friend_id for row in friendship_rows]

    users = [current_user]

    if friend_ids:
        friends = list(
            await db.scalars(
                select(User).where(User.id.in_(friend_ids))
            )
        )
        users.extend(friends)

    return users


async def _get_user_tasks_map(
    users: list[User],
    db: AsyncSession,
) -> dict[str, list[Task]]:
    user_ids = [str(user.id) for user in users]
    if not user_ids:
        return {}

    tasks = list(
        await db.scalars(
            select(Task).where(Task.user_id.in_(user_ids))
        )
    )

    result: dict[str, list[Task]] = {str(user.id): [] for user in users}
    for task in tasks:
        result.setdefault(str(task.user_id), []).append(task)

    return result


def _build_status(rank: int, total: int) -> str:
    if total <= 1:
        return 'Пока нет соперников'

    if rank == 1:
        return 'Ты на 1 месте'

    return f'Ты на {rank} месте'


@router.get('', response_model=list[ChallengeResponse])
async def get_challenges(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db_session),
):
    users = await _get_network_users(current_user, db)
    tasks_map = await _get_user_tasks_map(users, db)

    weekly_scores: list[tuple[str, int]] = []
    streak_scores: list[tuple[str, int]] = []

    for user in users:
        user_tasks = tasks_map.get(str(user.id), [])
        weekly_scores.append((str(user.id), _weekly_completed_tasks(user_tasks)))
        streak_scores.append((str(user.id), _calculate_streak_days(user_tasks)))

    weekly_scores.sort(key=lambda item: item[1], reverse=True)
    streak_scores.sort(key=lambda item: item[1], reverse=True)

    total_participants = len(users)

    user_weekly_value = next(
        (value for user_id, value in weekly_scores if user_id == str(current_user.id)),
        0,
    )
    weekly_leader_value = weekly_scores[0][1] if weekly_scores else 0
    weekly_rank = next(
        (index + 1 for index, (user_id, _) in enumerate(weekly_scores) if user_id == str(current_user.id)),
        1,
    )
    weekly_progress = 0.0 if weekly_leader_value <= 0 else user_weekly_value / weekly_leader_value

    user_streak_value = next(
        (value for user_id, value in streak_scores if user_id == str(current_user.id)),
        0,
    )
    streak_leader_value = streak_scores[0][1] if streak_scores else 0
    streak_rank = next(
        (index + 1 for index, (user_id, _) in enumerate(streak_scores) if user_id == str(current_user.id)),
        1,
    )
    streak_progress = 0.0 if streak_leader_value <= 0 else user_streak_value / streak_leader_value

    return [
        ChallengeResponse(
            id='weekly_tasks',
            kind='weekly_tasks',
            title='Кто закроет больше задач',
            subtitle='До конца недели',
            status=_build_status(weekly_rank, total_participants),
            progress=max(0.0, min(weekly_progress, 1.0)),
            participants=total_participants,
        ),
        ChallengeResponse(
            id='streak',
            kind='streak',
            title='Серия без пропусков',
            subtitle='Ежедневная активность',
            status=_build_status(streak_rank, total_participants),
            progress=max(0.0, min(streak_progress, 1.0)),
            participants=total_participants,
        ),
    ]