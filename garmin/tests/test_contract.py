"""Static contracts only; Monkey C compilation and simulator tests are separate."""
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    return (ROOT / 'source' / name).read_text(encoding='utf-8')


class SourceContracts(unittest.TestCase):
    def test_original_device_id_and_permissions(self):
        root = ET.parse(ROOT / 'manifest.xml').getroot()
        ns = {'iq': 'http://www.garmin.com/xml/connectiq'}
        app = root.find('iq:application', ns)
        self.assertEqual(app.attrib['id'], 'd7e8ce32a62c431fa5837c8151742ad1')
        products = [e.attrib['id'] for e in root.findall('.//iq:product', ns)]
        self.assertEqual(products[0], 'fr170')
        self.assertEqual(len(products), len(set(products)))
        permissions = [e.attrib['id'] for e in root.findall('.//iq:uses-permission', ns)]
        self.assertIn('Positioning', permissions)
        self.assertIn('Sensor', permissions)
        self.assertIn('Communications', permissions)

    def test_ui_pages_and_connectivity(self):
        text = source('FlightView.mc')
        for page in ['VOO', 'NAVEGACAO', 'TERMICA', 'PROVA', 'TEMPOS',
                     'ESTATISTICAS', 'COMPROVACOES', 'CONFIGURACOES', 'CONECTIVIDADE']:
            self.assertIn(page, text)
        for method in ['onNextPage', 'onPreviousPage', 'onSelect', 'onBack']:
            self.assertIn('function ' + method, text)
        self.assertIn('SEM LINK', text)
        self.assertIn('IGC: DESCONHECIDO', text)

    def test_session_owns_gps_and_expiry(self):
        text = source('FlightSession.mc')
        self.assertIn('Position.enableLocationEvents(Position.LOCATION_CONTINUOUS', text)
        self.assertIn('Position.enableLocationEvents(Position.LOCATION_DISABLE', text)
        self.assertIn('FIX_TIMEOUT_MS', text)
        self.assertIn('ambientPressure', text)
        self.assertIn('pressure != null', text)
        self.assertNotIn('enableLocationEvents', source('FlightView.mc'))

    def test_preferences_and_transport_validation(self):
        text = source('FlightSession.mc')
        self.assertIn('Storage.getValue(', text)
        self.assertIn('Storage.setValue(', text)
        self.assertIn('Communications.registerForPhoneAppMessages', text)
        self.assertIn('message.data', text)
        self.assertIn('lastSequence', text)
        self.assertIn('sessionId', text)
        self.assertIn('PACKET_TIMEOUT_MS', text)

    def test_no_false_bridge_claims(self):
        view = source('FlightView.mc')
        self.assertIn('AGUARDANDO ANDROID', view)
        self.assertIn('IGC: DESCONHECIDO', view)


if __name__ == '__main__':
    unittest.main()
