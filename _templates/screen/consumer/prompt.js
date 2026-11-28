const inputs = require('../../js/inputs');

module.exports = {
  // Non-interactive: hygen screen consumer my_screen --feature my_feature --arg "auth:login:login"
  prompt: ({ prompter, args }) => {
    if (args.arg !== undefined) {
      const split = args.arg.split(':');
      return Promise.resolve({
        feature: args.feature || args.name,
        arg: { cubit: split[0], module: split[1], state: split[2] },
      });
    }
    return prompter.prompt([
      {
        type: 'input',
        name: 'feature',
        message: 'Feature folder name (defaults to screen name):',
        initial: args.name,
      },
      inputs.screenCrudUI,
    ]);
  },
};
