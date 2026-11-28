const inputs = require('../../js/inputs');

module.exports = {
  // Non-interactive: hygen screen _widget my_screen --feature my_feature --widgets "Header,Footer,Card"
  prompt: ({ prompter, args }) => {
    if (args.widgets !== undefined) {
      return Promise.resolve({
        feature: args.feature || args.name,
        widgets: args.widgets
          ? args.widgets.split(',').map((w) => w.trim())
          : [],
      });
    }
    return prompter.prompt([
      {
        type: 'input',
        name: 'feature',
        message: 'Feature folder name (defaults to screen name):',
        initial: args.name,
      },
      inputs.widgetNames,
    ]);
  },
};
