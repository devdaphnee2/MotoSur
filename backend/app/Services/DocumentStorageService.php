<?php

namespace App\Services;

use App\Models\DriverDocument;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class DocumentStorageService
{
    public function store(UploadedFile $file, string $type, int $applicationId): DriverDocument
    {
        // Un nom aléatoire empêche l'accès par devinette sur les documents privés.
        $extension = $file->extension();
        $path = $file->storeAs(
            'driver-documents/'.$applicationId,
            Str::uuid()->toString().'.'.$extension,
            'local'
        );

        return DriverDocument::create([
            'application_id' => $applicationId,
            'type' => $type,
            'path' => $path,
            'mime_type' => $file->getMimeType(),
            'size' => $file->getSize(),
        ]);
    }

    public function delete(DriverDocument $document): void
    {
        Storage::disk('local')->delete($document->path);
        $document->delete();
    }

    public function contents(DriverDocument $document): ?string
    {
        return Storage::disk('local')->get($document->path);
    }
}
