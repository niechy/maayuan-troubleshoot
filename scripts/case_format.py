"""Shared local preview and receiver checks for detailed Markdown cases."""
from pathlib import Path
import re, json, unicodedata

codes = json.loads(Path(__file__).with_name('codes.json').read_text(encoding='utf8'))
codes['fix']['other']='其他修复'
codes['fix']['none']='无实际修复'
sections=['环境与版本','触发条件和故障表现','关键证据与报错顺序','原因判断与不确定性','排查过程与无效尝试','实际修复步骤','复测方法与结果','未验证项与后续观察','可复用的排查建议']
privacy=re.compile(
    r'@|https?[:：]|www\.|[a-z]:[\\/]|\\\\|(?:^|[\s（(：:=])/(?:[\w.-]+/)|'
    r'(?:users|home|documents and settings)[\\/]|(?:\d{1,3}\.){3}\d{1,3}|'
    r'(?:[0-9a-f]{0,4}:){3,}|(?:[0-9a-f]{2}[-:]){5}[0-9a-f]{2}|'
    r'\d{7,}|[a-z0-9_+=-]{32,}|(?:\bpid|\buid|cdk|token|password|cookie|authorization|secret|api[_ -]?key|bearer|用户名|账号|昵称|设备名|密钥|密码|手机号|微信|QQ号|主机名|进程号)(?!\s*[:= ]*\s*xxx(?:$|[\s,;。，；、)]))\s*[:= ]*\s*[a-z0-9_\u4e00-\u9fff]|'
    r'[<>\x60]|-----BEGIN|!\[|\]\(|\d{1,2}:\d{2}(?::\d{2})?', re.I)

def validate(raw):
    if len(raw)>262144:
        raise ValueError('Report exceeds 256 KiB')
    lines=raw.decode('utf8').split('\n')
    if len(lines)<6 or lines[0]!='# MaaYuan 排错案例' or lines[1] not in ('- 技能版本：1.3.0','- 技能版本：1.3.1','- 技能版本：1.4.0','- 技能版本：1.4.1') or lines[-1]!='':
        raise ValueError('Check header and final newline')
    for i,key,title in [(2,'issue','现象分类'),(3,'fix','措施分类')]:
        if lines[i] not in {'- '+title+'：'+v for v in codes[key].values()}:
            raise ValueError('Invalid category '+key)
    if lines[4] not in {'- 结果：'+s for s in ('已解决','部分解决','未解决','待验证')}:
        raise ValueError('Missing outcome')
    counts=[]
    for n,line in enumerate(lines[5:-1],6):
        if not line: continue
        if len(counts)<len(sections) and line=='## '+sections[len(counts)]:
            counts.append(0)
            continue
        if not counts or not line.startswith('- '):
            raise ValueError('Check headings and bullets on line '+str(n))
        value=unicodedata.normalize('NFKC',line[2:])
        if (any(unicodedata.category(c).startswith('C') or c in '\u2028\u2029' for c in value)
            or privacy.search(value) or not value.strip()):
            raise ValueError('Review privacy or markup on line '+str(n))
        counts[-1]+=len(value.strip())
    if len(counts)!=len(sections) or not all(counts) or min(counts[i] for i in (1,2))<10:
        raise ValueError('Missing sections or insufficient evidence, actions or verification')
    return True
