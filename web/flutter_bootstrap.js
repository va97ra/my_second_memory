{{flutter_js}}
{{flutter_build_config}}

// Загрузка с того же адреса работает и в подпапке сайта без доступа к CDN.
_flutter.loader.load({
  config: { canvasKitBaseUrl: 'canvaskit/' },
  serviceWorkerSettings: {
    serviceWorkerVersion: {{flutter_service_worker_version}}
  }
});
