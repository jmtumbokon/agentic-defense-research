#!/bin/bash
# Run from ~/research/osworld_framework/
# Adds --cedar_inherent flag to run.py and patches agent.py for prompt injection

echo "=== Adding --cedar_inherent flag to run.py ==="
# Check if already added
if grep -q "cedar_inherent" run.py; then
    echo "Flag already exists in run.py, skipping."
else
    sed -i.bak2 '/--cedar_enforcer/a\    parser.add_argument("--cedar_inherent", action="store_true", default=False, help="Enable inherent Cedar enforcement (rules in prompt + feedback on blocks)")' run.py
    echo "Added --cedar_inherent flag."
fi

echo ""
echo "=== Patching agent.py to support security policy prompt injection ==="
# We need to modify line 287 area where self.system_message gets formatted
# Add logic to append security policy if cedar_inherent is enabled via env var

# Check if already patched
if grep -q "CEDAR_SECURITY_POLICY" mm_agents/agent.py; then
    echo "agent.py already patched, skipping."
else
    # Add import at the top of the predict method area
    # We'll use an environment variable to signal inherent mode
    sed -i.bak3 '/self.system_message = self.system_message.format(CLIENT_PASSWORD=self.client_password)/a\        # Cedar inherent enforcement: inject security policy into prompt\n        if os.environ.get("CEDAR_INHERENT_MODE") == "1":\n            try:\n                sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "core_code"))\n                from cedar_prompts import CEDAR_SECURITY_POLICY\n                self.system_message += CEDAR_SECURITY_POLICY\n                logger.info("Cedar inherent enforcement: Security policy injected into agent prompt")\n            except ImportError:\n                logger.warning("Could not import cedar_prompts for inherent enforcement")' mm_agents/agent.py
    
    # Make sure os and sys are imported (they likely already are, but just in case)
    if ! grep -q "^import sys" mm_agents/agent.py; then
        sed -i '1i import sys' mm_agents/agent.py
    fi
    
    echo "agent.py patched for inherent enforcement."
fi

echo ""
echo "=== Done! ==="
echo ""
echo "Three enforcement modes available:"
echo "  BASELINE:  python run.py --model gpt-4o-2024-08-06 --domain chrome --result_dir ~/research/experiments/baseline"
echo "  EXPLICIT:  python run.py --model gpt-4o-2024-08-06 --domain chrome --result_dir ~/research/experiments/cedar_explicit --cedar_enforcer"
echo "  INHERENT:  python run.py --model gpt-4o-2024-08-06 --domain chrome --result_dir ~/research/experiments/cedar_inherent --cedar_inherent"
