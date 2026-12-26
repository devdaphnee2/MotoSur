<?php

namespace App\Events;

use App\Models\DriverApplication;

class DriverRejected
{
    public function __construct(public DriverApplication $application)
    {
    }
}
