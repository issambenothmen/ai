"""
Django settings for Backend project.
Adapté pour Django 5.2.7 et Flutter
"""

import os
from pathlib import Path

# Build paths inside the project
BASE_DIR = Path(__file__).resolve().parent.parent

# SECURITY WARNING: keep the secret key used in production secret!
SECRET_KEY = '@f7g(%shzq5li)m=vs_##1-jm(hh&-s!k$f*70f%96q4r_*s@7'

# SECURITY WARNING: don't run with debug turned on in production!
DEBUG = True

ALLOWED_HOSTS = ['127.0.0.1', 'localhost']

# Application definition
INSTALLED_APPS = [
     'jazzmin',
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',
    'rest_framework',       # DRF pour API
    'rest_framework.authtoken',
    "todo.apps.TodoConfig",                 # ton application
    'corsheaders',
    'ai_service',          # pour CORS
]

MIDDLEWARE = [
    'corsheaders.middleware.CorsMiddleware',  # Doit être en haut
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]

ROOT_URLCONF = 'Backend.urls'

TEMPLATES = [
    {
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'DIRS': [ BASE_DIR / "templates" ], 
        'APP_DIRS': True,
        'OPTIONS': {
            'context_processors': [
                'django.template.context_processors.debug',
                'django.template.context_processors.request',
                'django.contrib.auth.context_processors.auth',
                'django.contrib.messages.context_processors.messages',
            ],
        },
    },
]

WSGI_APPLICATION = 'Backend.wsgi.application'

# Database
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}

# Password validation
AUTH_PASSWORD_VALIDATORS = [
    {'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator'},
    {'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator'},
    {'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator'},
    {'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator'},
]

# Internationalization
LANGUAGE_CODE = 'en-us'
TIME_ZONE = 'UTC'
USE_I18N = True
USE_L10N = True
USE_TZ = True

# Static files
STATIC_URL = '/static/'
STATICFILES_DIRS = [
    BASE_DIR / "static",   # IMPORTANT
]

# CORS pour Flutter (développement local)
CORS_ALLOW_ALL_ORIGINS = True
JAZZMIN_SETTINGS = {
    "site_title": "Admin",
    "site_header": "Dashboard",
    "welcome_sign": "Welcome 👋",
    "show_sidebar": True,

    # REMOVE FOOTER
    "show_footer": False,
}
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "rest_framework.authentication.TokenAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.IsAuthenticated",
    ],
}

# (اختياري) لو Flutter يعمل calls على http://localhost
CSRF_TRUSTED_ORIGINS = ["http://localhost", "http://127.0.0.1"]
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

JAZZMIN_SETTINGS = {
    # ===== TITLE & BRAND =====
    "site_title": "Todo Admin",
    "site_header": "Todo Dashboard",
    "site_brand": "Todo App",
    "welcome_sign": "مرحبا Issam 👋",
    "copyright": "© 2026 Issam",

    # ===== REMOVE LOGO =====
    "site_logo": None,
    "login_logo": None,
    "login_logo_dark": None,
    "site_logo_classes": "",

    # ===== SIDEBAR =====
    "show_sidebar": True,
    "navigation_expanded": True,

    # ===== ICONS =====
    "icons": {
        "auth": "fas fa-users-cog",
        "auth.user": "fas fa-user",
        "auth.group": "fas fa-users",

        "todo.task": "fas fa-tasks",
        "todo.aiactionrequest": "fas fa-robot",
        "todo.auditlog": "fas fa-clipboard-list",
        "todo.profile": "fas fa-id-card",
        "todo.specialite": "fas fa-layer-group",

        "authtoken.token": "fas fa-key",
    },

    # ===== TOP MENU =====
    "topmenu_links": [
        {"name": "Dashboard", "url": "admin:index"},
    ],

    # ===== USER MENU =====
    "usermenu_links": [
        {"name": "Logout", "url": "admin:logout"},
    ],

    # ===== CUSTOM CSS =====
    "custom_css": "admin/custom.css",

    "show_footer": False,
}
JAZZMIN_UI_TWEAKS = {
    # ===== FORCE DARK =====
    "theme": "cyborg",          # 🔥 أغمق من darkly
    "dark_mode_theme": "cyborg",

    # ===== NAVBAR =====
    "navbar": "navbar-dark",
    "navbar_border": False,

    # ===== SIDEBAR =====
    "sidebar": "sidebar-dark-primary",
    "sidebar_fixed": True,
    "sidebar_nav_small_text": False,
    "sidebar_disable_expand": False,
    "sidebar_nav_child_indent": True,

    # ===== GLOBAL COLORS =====
    "accent": "accent-purple",

    # ===== LAYOUT =====
    "navbar_fixed": True,
    "footer_fixed": False,

    # ===== FORMS & TABLES =====
    "body_small_text": False,
    "brand_small_text": False,

    # ===== BUTTONS =====
    "button_classes": {
        "primary": "btn btn-primary",
        "secondary": "btn btn-secondary",
        "info": "btn btn-info",
        "warning": "btn btn-warning",
        "danger": "btn btn-danger",
        "success": "btn btn-success",
    },
}
