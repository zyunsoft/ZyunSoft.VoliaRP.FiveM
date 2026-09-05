(function () {
	'use strict';

	var progressTrack = document.getElementById('loading-progress');
	var progressBar = document.getElementById('loading-progress-bar');
	var progressValue = document.getElementById('loading-progress-value');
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
	});
})();
