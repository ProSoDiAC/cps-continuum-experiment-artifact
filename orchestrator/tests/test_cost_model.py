import copy
import pathlib
import yaml

from descriptor.validate import validate
from workload.components import COMPUTE_MS, compute_ms, effective_cost_model

ROOT = pathlib.Path(__file__).resolve().parents[2]


def _desc(name="rq2b"):
    return yaml.safe_load((ROOT / "experiments" / "descriptors" / f"{name}.yaml").read_text())


def test_defaults_when_not_declared():
    assert compute_ms({}, "state-estimator", "fog") == COMPUTE_MS["state-estimator"]["fog"]
    assert effective_cost_model(_desc("rq2")["application"]) == COMPUTE_MS


def test_declared_overrides_default():
    app = {"cost_model_ms": {"state-estimator": {"cloud": 55}}}
    assert compute_ms(app, "state-estimator", "cloud") == 55
    assert compute_ms(app, "state-estimator", "fog") == 80          # not declared: default
    assert compute_ms(app, "signal-controller", "cloud") == 15


def test_rq2b_declares_the_defaults_and_is_valid():
    d = _desc()
    assert effective_cost_model(d["application"]) == COMPUTE_MS
    assert validate(d) == []


def test_unknown_component_and_negative_cost_rejected():
    d = _desc(); d["application"]["cost_model_ms"]["ghost"] = {"fog": 1}
    assert validate(d)
    d = _desc(); d["application"]["cost_model_ms"]["state-estimator"]["cloud"] = -1
    assert validate(d)
    d = _desc(); d["application"]["cost_model_ms"]["state-estimator"]["moon"] = 1
    assert validate(d)
