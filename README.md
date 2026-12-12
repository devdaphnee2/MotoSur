# MotoSûr

Plateforme de réservation et de sécurisation des courses de moto-taxi au Cameroun.

## Structure du dépôt
- backend/ : API Laravel
- frontend/ : interface web React
- mobile/ : application Flutter
- documentation/ : API, guides, déploiement, tests, rapport

## Règles de travail
- Jamais de commit direct sur main ou develop.
- Une branche par tâche (feature/...), Pull Request vers develop, relecture par un autre membre.

## Installation du backend
cd backend
composer install
copy .env.example .env      (Windows)   php artisan key:generate
creer la base "motosur", puis : php artisan migrate
php artisan serve