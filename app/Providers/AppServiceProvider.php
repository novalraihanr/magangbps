<?php

namespace App\Providers;

use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Facades\URL;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
{
    $appUrl = config('app.url');

    if (!$this->app->runningInConsole()) {
        $hostHeader = request()->header('x-forwarded-host') ?: request()->header('host');
        if ($hostHeader && str_contains($hostHeader, ',')) {
            $hostHeader = trim(explode(',', $hostHeader)[0]);
        }

        $forwardedProto = request()->header('x-forwarded-proto');
        $scheme = (
            ($forwardedProto && str_contains(strtolower($forwardedProto), 'https')) ||
            request()->isSecure() ||
            (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] === 'on')
        ) ? 'https' : 'http';

        $appPort = $appUrl ? parse_url($appUrl, PHP_URL_PORT) : null;

        if (!empty($hostHeader)) {
            // Jika akses lokal (localhost/127.0.0.1) kehilangan port karena web server internal, pertahankan port dari APP_URL
            if (!str_contains($hostHeader, ':') && in_array($hostHeader, ['localhost', '127.0.0.1'], true) && $appPort) {
                URL::forceRootUrl($scheme . '://' . $hostHeader . ':' . $appPort);
            } else {
                URL::forceRootUrl($scheme . '://' . $hostHeader);
            }
        } elseif (!empty($appUrl)) {
            URL::forceRootUrl($appUrl);
        }

        if ($scheme === 'https') {
            URL::forceScheme('https');
        }
    } elseif (!empty($appUrl)) {
        URL::forceRootUrl($appUrl);
        if (str_starts_with((string) $appUrl, 'https://')) {
            URL::forceScheme('https');
        }
    }
}
}
