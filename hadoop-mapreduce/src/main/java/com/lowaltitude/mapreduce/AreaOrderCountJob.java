package com.lowaltitude.mapreduce;

import java.io.IOException;

import org.apache.hadoop.conf.Configuration;
import org.apache.hadoop.conf.Configured;
import org.apache.hadoop.fs.Path;
import org.apache.hadoop.io.IntWritable;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Job;
import org.apache.hadoop.mapreduce.Mapper;
import org.apache.hadoop.mapreduce.Reducer;
import org.apache.hadoop.mapreduce.lib.input.FileInputFormat;
import org.apache.hadoop.mapreduce.lib.output.FileOutputFormat;
import org.apache.hadoop.util.Tool;
import org.apache.hadoop.util.ToolRunner;

/**
 * Counts delivery orders by dt and start_area_id from ODS delivery_order CSV files.
 */
public class AreaOrderCountJob extends Configured implements Tool {
    private static final IntWritable ONE = new IntWritable(1);

    public static class AreaOrderCountMapper extends Mapper<LongWritable, Text, Text, IntWritable> {
        private final Text outputKey = new Text();

        @Override
        protected void map(LongWritable key, Text value, Context context) throws IOException, InterruptedException {
            String line = value.toString().trim();
            if (line.isEmpty() || line.startsWith("order_id,")) {
                return;
            }

            String[] fields = line.split(",", -1);
            if (fields.length < 15) {
                context.getCounter("area_order_count", "malformed_rows").increment(1);
                return;
            }

            String startAreaId = fields[1].trim();
            String orderStatus = fields[13].trim();
            String dt = fields[14].trim();

            if (startAreaId.isEmpty() || dt.isEmpty()) {
                context.getCounter("area_order_count", "missing_key_rows").increment(1);
                return;
            }

            if ("cancelled".equalsIgnoreCase(orderStatus)) {
                context.getCounter("area_order_count", "cancelled_orders").increment(1);
                return;
            }

            outputKey.set(dt + "\t" + startAreaId);
            context.write(outputKey, ONE);
        }
    }

    public static class AreaOrderCountReducer extends Reducer<Text, IntWritable, Text, IntWritable> {
        private final IntWritable result = new IntWritable();

        @Override
        protected void reduce(Text key, Iterable<IntWritable> values, Context context)
                throws IOException, InterruptedException {
            int sum = 0;
            for (IntWritable value : values) {
                sum += value.get();
            }
            result.set(sum);
            context.write(key, result);
        }
    }

    @Override
    public int run(String[] args) throws Exception {
        if (args.length != 2) {
            System.err.println("Usage: AreaOrderCountJob <input> <output>");
            return 2;
        }

        Configuration conf = getConf();
        conf.setBoolean("mapreduce.input.fileinputformat.input.dir.recursive", true);

        Job job = Job.getInstance(conf, "area-order-count");
        job.setJarByClass(AreaOrderCountJob.class);

        job.setMapperClass(AreaOrderCountMapper.class);
        job.setCombinerClass(AreaOrderCountReducer.class);
        job.setReducerClass(AreaOrderCountReducer.class);

        job.setOutputKeyClass(Text.class);
        job.setOutputValueClass(IntWritable.class);

        FileInputFormat.addInputPath(job, new Path(args[0]));
        FileOutputFormat.setOutputPath(job, new Path(args[1]));

        return job.waitForCompletion(true) ? 0 : 1;
    }

    public static void main(String[] args) throws Exception {
        int exitCode = ToolRunner.run(new AreaOrderCountJob(), args);
        System.exit(exitCode);
    }
}

