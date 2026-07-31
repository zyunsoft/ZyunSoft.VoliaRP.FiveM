/** @type {import('tailwindcss').Config} */
module.exports = {
	content: ['./src/**/UI/**/*.{html,njk,ts}'],
	theme: {
		extend: {
			fontFamily: {
				display: ['Oswald Variable', 'sans-serif'],
				sans: ['Montserrat Variable', 'sans-serif'],
			},
		},
	},
	plugins: [],
};
