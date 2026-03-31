from __future__ import annotations

from fastapi import Depends, Header, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.security import FirebaseTokenVerifier
from app.db.session import get_db_session
from app.models.user import User
from app.schemas.auth import AuthUser


async def get_auth_user(
    authorization: str | None = Header(default=None),
    x_mock_user_id: str | None = Header(default=None),
    x_mock_user_email: str | None = Header(default=None),
    x_mock_user_name: str | None = Header(default=None),
) -> AuthUser:
    if settings.auth_mode == 'mock':
        user_id = x_mock_user_id or 'dev-user-1'
        return AuthUser(
            external_id=user_id,
            email=x_mock_user_email,
            display_name=x_mock_user_name,
            provider='mock',
        )

    if not authorization or not authorization.lower().startswith('bearer '):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail='Missing bearer token')

    token = authorization.split(' ', 1)[1]

    if settings.auth_mode == 'firebase':
        verifier = FirebaseTokenVerifier()
        try:
            payload = verifier.verify(token)
        except Exception as exc:  # noqa: BLE001
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail='Invalid Firebase token') from exc

        return AuthUser(
            external_id=payload['uid'],
            email=payload.get('email'),
            display_name=payload.get('name'),
            provider='firebase',
        )

    if settings.auth_mode == 'jwt':
        raise HTTPException(
            status_code=status.HTTP_501_NOT_IMPLEMENTED,
            detail='Custom JWT auth is not implemented yet',
        )

    raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail='Unknown auth mode')


async def get_or_create_current_user(
    auth_user: AuthUser = Depends(get_auth_user),
    db: AsyncSession = Depends(get_db_session),
) -> User:
    result = await db.execute(select(User).where(User.external_id == auth_user.external_id))
    user = result.scalar_one_or_none()

    if user is None:
        user = User(
            external_id=auth_user.external_id,
            email=auth_user.email,
            display_name=auth_user.display_name,
            auth_provider=auth_user.provider,
        )
        db.add(user)
        await db.commit()
        await db.refresh(user)
        return user

    updated = False
    if auth_user.email and user.email != auth_user.email:
        user.email = auth_user.email
        updated = True
    if auth_user.display_name and user.display_name != auth_user.display_name:
        user.display_name = auth_user.display_name
        updated = True

    if updated:
        await db.commit()
        await db.refresh(user)

    return user
