<?php

// Chaque module a son fichier dans routes/api/ (évite les conflits Git).
foreach (glob(__DIR__ . '/api/*.php') as $file) {
    require $file;
}
