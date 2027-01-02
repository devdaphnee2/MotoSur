<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Driver;
use App\Models\DriverLocation;
use App\Models\DriverLocationHistory;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DriverLocationController extends Controller
{
    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'heading' => ['nullable', 'numeric', 'between:0,360'],
            'speed' => ['nullable', 'numeric', 'min:0'],
            'accuracy' => ['nullable', 'numeric', 'min:0'],
        ]);

        $driver = $request->user()->driver;
        $recordedAt = now();

        $location = DriverLocation::updateOrCreate(
            ['driver_id' => $driver->id],
            [...$data, 'recorded_at' => $recordedAt]
        );

        DriverLocationHistory::create([
            'driver_id' => $driver->id,
            ...$data,
            'recorded_at' => $recordedAt,
        ]);

        return ApiResponse::success($this->serializeLocation($location), 'Position mise à jour.');
    }

    public function setAvailability(Request $request): JsonResponse
    {
        $data = $request->validate([
            'available' => ['required', 'boolean'],
        ]);

        $driver = $request->user()->driver;
        $driver->update(['available' => $data['available']]);

        return ApiResponse::success([
            'available' => $driver->available,
        ], 'Disponibilité mise à jour.');
    }

    public function nearby(Request $request): JsonResponse
    {
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'radius' => ['nullable', 'numeric', 'between:0.1,100'],
            'fresh_minutes' => ['nullable', 'integer', 'between:1,1440'],
        ]);

        $radius = (float) ($data['radius'] ?? 10);
        $freshMinutes = (int) ($data['fresh_minutes'] ?? 15);
        $latitude = (float) $data['latitude'];
        $longitude = (float) $data['longitude'];

        $drivers = Driver::query()
            ->where('status', 'approved')
            ->where('available', true)
            ->with(['user:id,first_name,last_name,phone', 'location'])
            ->whereHas('location', fn ($query) => $query
                ->where('recorded_at', '>=', now()->subMinutes($freshMinutes)))
            ->get()
            ->map(function (Driver $driver) use ($latitude, $longitude) {
                $location = $driver->location;
                $distance = $this->haversineDistance(
                    $latitude,
                    $longitude,
                    (float) $location->latitude,
                    (float) $location->longitude
                );

                return [
                    'id' => $driver->id,
                    'name' => trim(($driver->user->first_name ?? '') . ' ' . ($driver->user->last_name ?? '')),
                    'phone' => $driver->user->phone,
                    'distance_km' => round($distance, 2),
                    'location' => $this->serializeLocation($location),
                ];
            })
            ->filter(fn (array $driver) => $driver['distance_km'] <= $radius)
            ->sortBy('distance_km')
            ->values();

        return ApiResponse::success($drivers);
    }

    public function history(Request $request, Driver $driver): JsonResponse
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
        ]);

        $history = $driver->locationHistory()
            ->when($data['from'] ?? null, fn ($query, $from) => $query->where('recorded_at', '>=', $from))
            ->when($data['to'] ?? null, fn ($query, $to) => $query->where('recorded_at', '<=', $to))
            ->orderByDesc('recorded_at')
            ->limit(500)
            ->get()
            ->map(fn (DriverLocationHistory $location) => $this->serializeLocation($location));

        return ApiResponse::success($history);
    }

    public function estimate(Request $request): JsonResponse
    {
        $data = $request->validate([
            'origin_latitude' => ['required', 'numeric', 'between:-90,90'],
            'origin_longitude' => ['required', 'numeric', 'between:-180,180'],
            'destination_latitude' => ['required', 'numeric', 'between:-90,90'],
            'destination_longitude' => ['required', 'numeric', 'between:-180,180'],
        ]);

        $distanceKm = $this->haversineDistance(
            (float) $data['origin_latitude'],
            (float) $data['origin_longitude'],
            (float) $data['destination_latitude'],
            (float) $data['destination_longitude']
        );

        return ApiResponse::success([
            'distance_km' => round($distanceKm, 2),
            'estimated_minutes' => (int) ceil(($distanceKm / 30) * 60),
            'method' => 'haversine',
        ]);
    }

    private function haversineDistance(float $lat1, float $lon1, float $lat2, float $lon2): float
    {
        $earthRadiusKm = 6371.0;
        $latDelta = deg2rad($lat2 - $lat1);
        $lonDelta = deg2rad($lon2 - $lon1);
        $a = sin($latDelta / 2) ** 2
            + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($lonDelta / 2) ** 2;

        return $earthRadiusKm * 2 * atan2(sqrt($a), sqrt(max(0, 1 - $a)));
    }

    private function serializeLocation(DriverLocation|DriverLocationHistory $location): array
    {
        return [
            'latitude' => $location->latitude,
            'longitude' => $location->longitude,
            'heading' => $location->heading,
            'speed' => $location->speed,
            'accuracy' => $location->accuracy,
            'recorded_at' => $location->recorded_at,
        ];
    }
}
