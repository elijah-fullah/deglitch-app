"""Cloud entrypoint: existing forecasting API plus bounded AI assistant and Redis rate limits."""
import os
from api.main import app
from api.ai_assistant import router as ai_router
from slowapi import Limiter
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
from slowapi.util import get_remote_address
from slowapi import _rate_limit_exceeded_handler
limiter = Limiter(key_func=get_remote_address, storage_uri=os.getenv("REDIS_URL", "redis://redis:6379/0"), default_limits=[os.getenv("API_RATE_LIMIT", "60/minute")])
app.state.limiter = limiter
app.add_middleware(SlowAPIMiddleware)
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
app.include_router(ai_router)
