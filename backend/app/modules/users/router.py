from fastapi import APIRouter, Depends

from app.dependencies.auth import get_or_create_current_user
from app.models.user import User
from app.schemas.user import UserRead

router = APIRouter()


@router.get('/me', response_model=UserRead)
async def get_me(
    current_user: User = Depends(get_or_create_current_user),
):
    return current_user