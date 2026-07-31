import colorMixFunction from '@csstools/postcss-color-mix-function';
import oklabFunction from '@csstools/postcss-oklab-function';
import autoprefixer from 'autoprefixer';
import postcssPresetEnv from 'postcss-preset-env';

export default {
	plugins: [
		oklabFunction({ preserve: false }),
		colorMixFunction({ preserve: false }),
		postcssPresetEnv({
			features: {
				'color-functional-notation': true,
			},
		}),
		autoprefixer(),
	],
};
