(function () {
	'use strict';

	var progressTrack = document.getElementById('loading-progress');
	var progressBar = document.getElementById('loading-progress-bar');
	var progressValue = document.getElementById('loading-progress-value');
	var loadingMessage = document.getElementById('loading-message');
	var currentPercentage = 0;

	window.addEventListener('message', function (event) {
		var data = event.data;

		if (!data || data.eventName !== 'loadProgress' || typeof data.loadFraction !== 'number') {
			return;
		}

		var percentage = Math.round(Math.min(1, Math.max(0, data.loadFraction)) * 100);

		if (percentage < currentPercentage) {
			return;
		}

		currentPercentage = percentage;

		progressBar.style.animation = 'none';
		progressBar.style.width = percentage + '%';
		progressTrack.setAttribute('aria-valuenow', percentage.toString());
		progressValue.textContent = percentage + '%';

		if (percentage >= 95) {
			loadingMessage.textContent = 'Завершуємо підготовку';
		} else if (percentage >= 55) {
			loadingMessage.textContent = 'Завантажуємо ігровий світ';
		} else {
			loadingMessage.textContent = 'Підключення до сервера';
		}
	});
})();
