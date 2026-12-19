# -----------------------------------------------------------------------------
# ItemSemanticLab
# A jamovi module for the semantic similarity of scale items and its
# psychometric link.
#
# Copyright (C) 2026 Arquímedes De León Chacón Chacón
#
# This file is part of ItemSemanticLab; see the GNU General Public License
# v3.0 or later in the LICENSE file.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# The two example analyses of the Data Library (.omv), built with jamovi's own
# server code.
# ES: Los dos análisis de ejemplo de la Data Library (.omv), construidos con el
# propio código del servidor de jamovi.
#
# Writes data/ItemSemanticLab_AOT-SJT.omv and data/ItemSemanticLab_BFI-25.omv:
# each one is the data set with one ItemSemanticLab analysis whose options are
# already filled in (texts, definitions, factors), ready to run.
#
# Inputs, relative to the repository root:
#   data/itemsemanticlab_aot_sjt.csv, data/itemsemanticlab_bfi.csv  the data
#   docs/examples/*.txt  the texts of the boxes (data-raw/make_example_boxes.R)
#
# Requirements: the Python bundled with a jamovi 28.19 installation (it carries
# the jamovi server package) and the ItemSemanticLab module installed in that
# jamovi, whose jamovi-full.yaml gives the options and the version saved in the
# files. The script refuses to overwrite existing files: delete or move the old
# .omv first.
#
# Usage (from the repository root, PowerShell):
#   & 'C:\jamovi-current\jamovi\Frameworks\python\python.exe' `
#       data-raw/make_example_omv.py [--repo .] [--jamovi C:\jamovi-current] `
#       [--module-dir <installed module folder>] [aot] [bfi]
# (Use the python.exe of your jamovi installation; with no aot/bfi argument
# both files are written.)
#
# ES: Escribe los dos .omv de data/ (los datos con un análisis de ItemSemanticLab
# con las opciones ya rellenadas). Lee los CSV de data/ y los textos de
# docs/examples/. Debe ejecutarse con el Python que trae una instalación de
# jamovi 28.19 y con el módulo ItemSemanticLab instalado en ese jamovi. No
# sobrescribe archivos existentes. Uso: desde la raíz del repositorio, como
# arriba; --jamovi indica la carpeta de jamovi (por defecto C:\jamovi-current).
# -----------------------------------------------------------------------------

import argparse, os, sys, tempfile, types, yaml

ap = argparse.ArgumentParser(description='Build the example .omv files of ItemSemanticLab.')
ap.add_argument('which', nargs='*', choices=['aot', 'bfi'], help='files to build (default: both)')
ap.add_argument('--repo', default='.', help='repository root (default: current folder)')
ap.add_argument('--jamovi', default=r'C:\jamovi-current', help=r'jamovi installation (default: C:\jamovi-current)')
ap.add_argument('--module-dir', default=None,
                help='installed ItemSemanticLab module (default: %%APPDATA%%\\jamovi\\modules\\ItemSemanticLab)')
args = ap.parse_args()

REPO = os.path.abspath(args.repo)
MODDIR = args.module_dir or os.path.join(os.environ.get('APPDATA', ''), 'jamovi', 'modules', 'ItemSemanticLab')

from jamovi.server.project import Project
from jamovi.server.dataset.storefactory import StoreFactory
from jamovi.server import formatio
from jamovi.server.formatio import omv
from jamovi.server.modules.modules import Modules
from jamovi.server import jamovi_pb2 as jcoms
from jamovi.server.appinfo import app_info
# Same values jamovi 28.19 gets from Resources/version and env.conf (JAMOVI_R_VERSION).
# ES: Los mismos valores que jamovi 28.19 toma de Resources/version y env.conf.
with open(os.path.join(args.jamovi, 'jamovi', 'Resources', 'version')) as _f:
    app_info._version = _f.read().strip()
app_info._r_version = '4.6.0-x64'

def txt(name):
    with open(os.path.join(REPO, 'docs', 'examples', name), encoding='utf-8') as f:
        return f.read().replace('\r\n', '\n').rstrip('\n')

# Module metadata parsed by jamovi's own parser from the installed module.
# ES: Metadatos del módulo leídos con el propio analizador de jamovi.
with open(os.path.join(MODDIR, 'jamovi-full.yaml'), encoding='utf-8') as f:
    defn = yaml.safe_load(f)
mods_obj = Modules.__new__(Modules)
meta = Modules._parse_module_defn(mods_obj, defn, MODDIR)
print('module', meta.name, meta.version, 'incompatible', meta.incompatible, [a.name for a in meta.analyses])

class StubModules:
    def add_listener(self, *a, **k): pass
    def get(self, ns):
        if ns == meta.name: return meta
        raise KeyError(ns)

def new_project():
    tmp = tempfile.mkdtemp(prefix='isl_omv_')
    class StubInstance:
        def __init__(self):
            self.session = types.SimpleNamespace(modules=StubModules(), get_language=lambda: '', session_temp=os.path.join(tmp, 'sess'))
            os.makedirs(self.session.session_temp)
            self._buffer_path = os.path.join(tmp, 'buffer')
            self.instance_path = os.path.join(tmp, 'inst'); os.makedirs(self.instance_path)
            self.session_temp = os.path.join(tmp, 'stemp'); os.makedirs(self.session_temp)
        def create_store(self): return StoreFactory.create(self._buffer_path, 'shmem')
    return Project(StubInstance())

def build(csv, out, values, measure_overrides=None):
    if os.path.exists(out): raise SystemExit('refusing to overwrite ' + out)
    p = new_project()
    formatio.read(p, os.path.join(REPO, 'data', csv), lambda *a: None, {})
    ds = p.get_dataset()
    if measure_overrides:
        from jamovi.server.instance import MeasureType
        for i in range(ds.column_count):
            c = ds[i]
            mt = measure_overrides(c.name)
            if mt is not None:
                c.change(measure_type=getattr(MeasureType, mt))
    an = p.analyses.create(1, 'semsim', 'ItemSemanticLab')
    for k, v in values.items():
        an.options.set_value(k, v)
    v = meta.version
    title = [a for a in defn['analyses'] if a['name'] == 'semsim'][0]['title']
    r = jcoms.AnalysisResponse()
    r.analysisId = an.id
    r.index = 1  # jamovi's 1-based position; the trailing annotation gets 2
    r.name = 'semsim'
    r.ns = 'ItemSemanticLab'
    r.version = (v[0] << 24) | (v[1] << 16) | (v[2] << 8) | (v[3] if len(v) > 3 else 0)
    r.status = jcoms.AnalysisStatus.Value('ANALYSIS_COMPLETE')
    r.results.title = title
    r.results.status = jcoms.AnalysisStatus.Value('ANALYSIS_COMPLETE')
    r.results.group.SetInParent()
    an.results = r
    omv.write(p, out, lambda *a: None)
    print('wrote', out)

aot = dict(scenarioMode=True,
           itemsText=txt('aot-sjt_item_texts.txt'),
           definitionsText=txt('aot-sjt_construct_definitions.txt'),
           scenFactors=[{'label': 'SearchQuantity', 'vars': [['AOT%02d' % i] for i in range(1, 5)]},
                        {'label': 'SearchDirection', 'vars': [['AOT%02d' % i] for i in range(5, 12)]},
                        {'label': 'OverconfidenceAvoidance', 'vars': [['AOT%02d' % i] for i in range(12, 17)]}],
           factors=[])
bfi = dict(factors=[{'label': lab, 'vars': ['%s%d' % (lab[0], i) for i in range(1, 6)]}
                    for lab in ('Agreeableness', 'Conscientiousness', 'Extraversion', 'Neuroticism', 'Openness')],
           itemsText=txt('bfi-25_item_texts.txt'),
           definitionsText=txt('bfi-25_construct_definitions.txt'),
           negItems=[[x] for x in txt('bfi-25_negatively_worded_items.txt').split('\n') if x.strip()],
           scenarioMode=False)
items = {'%s%d' % (l, i) for l in 'ACENO' for i in range(1, 6)}
which = args.which or ['aot', 'bfi']
if 'aot' in which:
    build('itemsemanticlab_aot_sjt.csv', os.path.join(REPO, 'data', 'ItemSemanticLab_AOT-SJT.omv'), aot)
if 'bfi' in which:
    build('itemsemanticlab_bfi.csv', os.path.join(REPO, 'data', 'ItemSemanticLab_BFI-25.omv'), bfi,
          lambda n: 'ORDINAL' if n in items else ('CONTINUOUS' if n == 'age' else None))
