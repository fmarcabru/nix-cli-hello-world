import click 


@click.command()
@click.argument("name", default="World")
def cli(name):
    """ Say hello. """
    click.echo(f"Hello, {name}!")
