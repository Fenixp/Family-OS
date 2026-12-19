"""Add trust for one GHCR repository. Run as root on the target, with a trusted public key."""
import sys, json, re, os, shutil, tempfile
from pathlib import Path

def configure(root, image, pub):
    if not re.fullmatch(r'ghcr\.io/[a-z0-9][a-z0-9-]*/[a-z0-9][a-z0-9._-]*',image):
        raise ValueError('Use ghcr.io/owner/family-os in lowercase without tag')
    key=pub.read_bytes()
    if not key.startswith(b'-----BEGIN PUBLIC KEY-----'):
        raise ValueError('Expected cosign.pub')
    policy=root/'policy.json'
    data=json.loads(policy.read_text())
    rules=data.setdefault('transports',{}).setdefault('docker',{})
    entry=[dict(type='sigstoreSigned',keyPath='/etc/containers/family.pub',
                signedIdentity=dict(type='matchRepository'))]
    if any(k.startswith(image+':') or k.startswith(image+'@') for k in rules):
        raise ValueError('Review existing tag/digest rules first')
    if rules.get(image,entry)!=entry:
        raise ValueError('Conflicting repository rule')
    rules[image]=entry
    reg=root/'registries.d'
    reg.mkdir(exist_ok=True)
    files={root/'family.pub':key,reg/'family.yaml':f'docker:\n  "{image}":\n    use-sigstore-attachments: true\n'.encode()}
    for p,b in files.items():
        if p.exists() and p.read_bytes()!=b:
            raise ValueError(f'Conflict in {p}')
    backup=root/'policy.before-family.json'
    if not backup.exists():
        shutil.copy2(policy,backup)
    for p,b in files.items():
        p.write_bytes(b)
        p.chmod(0o644)
    with tempfile.NamedTemporaryFile(dir=root,delete=False) as f:
        f.write((json.dumps(data,indent=2)+'\n').encode())
        os.fchmod(f.fileno(),0o644)
    os.replace(f.name,policy)

if __name__=='__main__':
    if len(sys.argv)!=3 or os.geteuid()!=0:
        sys.exit('sudo python3 trust.py ghcr.io/owner/family-os cosign.pub')
    configure(Path('/etc/containers'),sys.argv[1],Path(sys.argv[2]))
