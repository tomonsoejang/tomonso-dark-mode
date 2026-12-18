import {m} from 'malevic';

import type {ViewProps} from '../../../definitions';
import {PRIVACY_URL, TERMS_URL, getHelpURL} from '../../../utils/links';
import {getLocalMessage} from '../../../utils/locales';

import {AppVersion} from './version';

export function AboutTab(_props: ViewProps): Malevic.Child {
    return <div class="settings-tab about-tab">
        <AppVersion />
        <div>
            <a href={getHelpURL()} target="_blank" rel="noopener noreferrer">{getLocalMessage('help')}</a>
        </div>
        <div>
            <a href={PRIVACY_URL} target="_blank" rel="noopener noreferrer">
                Privacy Policy
            </a>
        </div>
        <div>
            <a href={TERMS_URL} target="_blank" rel="noopener noreferrer">
                Terms of Use
            </a>
        </div>
        <div>
            <a href="../assets/licenses.txt" target="_blank" rel="noopener noreferrer">
                Open-source licences
            </a>
        </div>
    </div>;
}
