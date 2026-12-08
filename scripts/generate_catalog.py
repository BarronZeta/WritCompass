"""Reproduce the Lua catalog from the reviewed, provenance-bearing JSON facts."""
import argparse,json
from pathlib import Path
def lua(v):
    if v is None:return 'nil'
    if isinstance(v,bool):return 'true' if v else 'false'
    if isinstance(v,(int,float)):return str(v)
    if isinstance(v,str):return json.dumps(v,ensure_ascii=False)
    if isinstance(v,list):return '{'+','.join(lua(x) for x in v)+'}'
    return '{'+','.join('['+lua(k)+']='+lua(x) for k,x in v.items() if x is not None)+'}'
def generate(data):
    records={int(k):v for k,v in data['catalog'].items()};hubs={int(k):v for k,v in data['hubs'].items()}
    return '-- Generated static catalog. Sources and uncertainty: DATA-SOURCES.md\nlocal _,W=...\nW.Catalog='+lua(records)+'\nW.Hubs='+lua(hubs)+'\nW.DataDate='+lua(data['reviewed'])+'\n'
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--output',type=Path,required=True);p.add_argument('--check',action='store_true');args=p.parse_args()
    data=json.loads((Path(__file__).resolve().parents[1]/'data/catalog.json').read_text(encoding='utf-8'));result=generate(data)
    if args.check:assert args.output.read_text(encoding='utf-8')==result,'Catalog differs from reviewed JSON'
    else:args.output.write_text(result,encoding='utf-8')
    print('Catalog generation verified' if args.check else 'Catalog generated')
