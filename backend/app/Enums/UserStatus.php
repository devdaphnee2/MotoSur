<?php

namespace App\Enums;

enum UserStatus: string
{
    case Pending = 'pending';       // téléphone non vérifié
    case Active = 'active';
    case Suspended = 'suspended';
}
