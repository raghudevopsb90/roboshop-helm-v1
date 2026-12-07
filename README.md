# roboshop-helm-v1

Helm charts for the Roboshop Kubernetes manifests.

| Chart | Release name | What it installs |
| --- | --- | --- |
| `db` | `db` | mongodb, mysql, redis, rabbitmq |
| `roboshop` | `roboshop` | frontend, catalogue, user, cart, shipping, payment, ratings, orders, notification |

Service names stay `mysql`, `cart`, `frontend`, and so on. The apps call each other by those names, so the chart does not prefix them with the release name.

## Environments

Each environment is a directory of values files, one file per component:

```
env-dev/
  common.yaml          # namespace, image registry, shared settings
  cart.yaml
  catalogue.yaml
  ...
```

`common.yaml` is merged into both releases. Each component file only sets `components.<name>`, so Helm can merge them with repeated `-f` flags.

To add an environment, copy the directory and change what differs (namespace, image tags, replicas, passwords, service type):

```bash
cp -R env-dev env-qa
# edit env-qa/common.yaml and any component file
./install.sh qa
```

`install.sh` reads `namespace.name` from that directory and passes it to `helm --namespace`.

## Install

From this directory, with `kubectl` aimed at the target cluster:

```bash
make install ENV=dev
```

`make` with no target lists the commands. `make install` installs the `db` release first, then `roboshop`. `ENV` selects the directory (`ENV=dev` uses `env-dev`). Render without a cluster:

```bash
make template ENV=dev
make lint ENV=dev
```

`./install.sh dev` and `./install.sh dev template` call the same Make targets.

The same commands by hand:

```bash
helm upgrade --install db ./db -n roboshop --create-namespace \
  -f env-dev/common.yaml \
  -f env-dev/mongodb.yaml \
  -f env-dev/mysql.yaml \
  -f env-dev/redis.yaml \
  -f env-dev/rabbitmq.yaml

helm upgrade --install roboshop ./roboshop -n roboshop \
  -f env-dev/common.yaml \
  -f env-dev/frontend.yaml \
  -f env-dev/catalogue.yaml \
  -f env-dev/user.yaml \
  -f env-dev/cart.yaml \
  -f env-dev/shipping.yaml \
  -f env-dev/payment.yaml \
  -f env-dev/ratings.yaml \
  -f env-dev/orders.yaml \
  -f env-dev/notification.yaml
```

Application images are `imageRegistry` from `common.yaml` plus `image.name` and `image.tag` in the component file. Database images set `image.repository` directly (`mysql`, `mongo`, `redis`, `rabbitmq`). For a private registry, set `imagePullSecrets` in `common.yaml`.

Set `enabled: false` in a component file to leave that component out of the release.
