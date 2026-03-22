#!/usr/bin/env python3
# pyright: reportMissingImports=false
import argparse
from google.protobuf import struct_pb2
from openshell import SandboxClient, SandboxError
from openshell._proto import datamodel_pb2, openshell_pb2


def build_spec(name: str, image: str) -> datamodel_pb2.SandboxSpec:
    spec = datamodel_pb2.SandboxSpec()
    spec.template.image = image

    pod_template = struct_pb2.Struct()
    pod_template.update(
        {
            "spec": {
                "containers": [
                    {
                        "name": "agent",
                        "image": image,
                        "securityContext": {
                            "privileged": True,
                            "runAsUser": 0,
                            "capabilities": {
                                "add": [
                                    "SYS_ADMIN",
                                    "NET_ADMIN",
                                    "SYS_PTRACE",
                                    "SYSLOG",
                                ]
                            },
                        },
                        "volumeMounts": [
                            {
                                "name": "host-run-netns",
                                "mountPath": "/run/netns",
                                "mountPropagation": "Bidirectional",
                            }
                        ],
                    }
                ],
                "volumes": [
                    {
                        "name": "host-run-netns",
                        "hostPath": {
                            "path": "/run/netns",
                            "type": "DirectoryOrCreate",
                        },
                    }
                ],
            }
        }
    )
    spec.template.pod_template.CopyFrom(pod_template)
    return spec


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--gateway")
    parser.add_argument("--endpoint", default="openshell-host.cancilico.dev:30051")
    parser.add_argument("--name", required=True)
    parser.add_argument("--image", required=True)
    parser.add_argument("--timeout-seconds", type=float, default=300.0)
    args = parser.parse_args()

    if args.gateway:
        client = SandboxClient.from_active_cluster(cluster=args.gateway, timeout=args.timeout_seconds)
    else:
        client = SandboxClient(args.endpoint, timeout=args.timeout_seconds)

    try:
        client.delete(args.name)
        try:
            client.wait_deleted(args.name, timeout_seconds=120.0)
        except Exception:
            pass
    except Exception:
        pass

    spec = build_spec(args.name, args.image)
    response = client._stub.CreateSandbox(
        openshell_pb2.CreateSandboxRequest(spec=spec, name=args.name),
        timeout=args.timeout_seconds,
    )
    if not response.sandbox.name:
        raise SandboxError("CreateSandbox returned empty sandbox name")

    sandbox = client.wait_ready(args.name, timeout_seconds=args.timeout_seconds)
    print(f"created sandbox {sandbox.name} via OpenShell SDK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
