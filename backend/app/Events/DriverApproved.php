<?php

namespace App\Events;

use App\Models\DriverApplication;

class DriverApproved
{
    public function __construct(public DriverApplication $application)
    {
    }
}
